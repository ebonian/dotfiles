#!/usr/bin/env bash
# Interactive cleanup of old NixOS generations (`just clean`), then GC.
# "Everything old" also deletes old home-manager and user-profile generations.
set -euo pipefail

# before the first rebuild that installs gum, borrow it from the locked nixpkgs
if ! command -v gum >/dev/null; then
  repo=$(cd "$(dirname "$0")/.." && pwd)
  node=$(jq -r '.nodes.root.inputs.nixpkgs' "$repo/flake.lock")
  rev=$(jq -r --arg n "$node" '.nodes[$n].locked.rev' "$repo/flake.lock")
  exec nix shell "github:nixos/nixpkgs/$rev#gum" -c bash "$0" "$@"
fi

profile=/nix/var/nix/profiles/system
booted=$(readlink -f /run/booted-system)

gens=$(nixos-rebuild list-generations --json 2>/dev/null)
current=$(jq -r '.[] | select(.current) | .generation' <<<"$gens")
lines=()
while IFS=$'\t' read -r gen date kernel; do
  label=$(printf '%-5s %s  kernel %s' "$gen" "$(date -d "$date" '+%a %d %b %Y %H:%M')" "$kernel")
  if [ "$(readlink -f "$profile-$gen-link")" = "$booted" ]; then
    label+="  (booted now)"
  fi
  lines+=("$label")
done < <(jq -r '.[] | select(.current | not) | [.generation, .date, .kernelVersion] | @tsv' <<<"$gens")

free_before=$(df --output=avail -B1 /nix/store | tail -1)
gum style --bold "NixOS builds" "Current: build $current (always kept)" "Disk free: $(numfmt --to=iec "$free_before")"
echo

if [ ${#lines[@]} -eq 0 ]; then
  echo "No old builds to delete."
  if gum confirm "Run garbage collection anyway?"; then
    sudo nix-collect-garbage
  fi
  exit 0
fi

ALL="★ Everything old: every build above + old home-manager generations"
picked=$(gum choose --no-limit --height 20 \
  --header "Pick builds to delete: space = select, enter = confirm, esc = quit" \
  "$ALL" "${lines[@]}") || exit 0
[ -z "$picked" ] && { echo "Nothing selected."; exit 0; }

if grep -qxF "$ALL" <<<"$picked"; then
  gum confirm "Delete ALL ${#lines[@]} old builds and old home-manager generations, then garbage-collect?" || exit 0
  # home-manager/user generations live under ~/.local/state, which root's pass skips
  nix-collect-garbage -d
  sudo nix-collect-garbage -d
else
  mapfile -t ids < <(awk '{print $1}' <<<"$picked")
  gum confirm "Delete build(s) ${ids[*]}, then garbage-collect?" || exit 0
  sudo nix-env --delete-generations "${ids[@]}" -p "$profile"
  sudo nix-collect-garbage
fi

# drop the deleted builds from the boot menu
sudo /run/current-system/bin/switch-to-configuration boot >/dev/null

free_after=$(df --output=avail -B1 /nix/store | tail -1)
echo
gum style --bold "Done. Freed $(numfmt --to=iec $((free_after - free_before > 0 ? free_after - free_before : 0)))." \
  "Remaining builds:"
nixos-rebuild list-generations 2>/dev/null | head -11
