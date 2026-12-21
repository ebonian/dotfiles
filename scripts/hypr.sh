#!/usr/bin/env bash
# Try Hyprland config edits live, without a rebuild.
#
#   just hypr dev      point ~/.config/hypr at this repo's files: every save
#                      reloads Hyprland at once
#   just hypr off      back to the built config (your repo edits are kept)
#   just hypr revert   throw away uncommitted Hyprland edits in the repo
#   just hypr status   (default) mode, edited files, config errors
#   just rebuild       makes the edits permanent; it leaves live mode first
#
# Live mode swaps home-manager's links for links into the repo. Those files are
# marked `force` in modules/home/desktop/hyprland.nix, so a plain
# `nixos-rebuild switch` replaces the swapped links too. They aren't flagged
# as collisions.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
host=$(hostname)
src=modules/home/desktop/hyprland
hostfile=hosts/$host/hyprland.lua
hypr=$HOME/.config/hypr
# The active home-manager generation's files: what the built links point at.
built=$(readlink -f "$HOME/.local/state/home-manager/gcroots/current-home/home-files")

paths=("$src")
[ -f "$repo/$hostfile" ] && paths+=("$hostfile")

is_live() { [[ $(readlink "$hypr/hyprland.lua" 2>/dev/null) == "$repo"/* ]]; }

reload() {
    [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] || return 0
    hyprctl reload >/dev/null
    local errs
    errs=$(hyprctl configerrors)
    if [ -n "${errs//[[:space:]]/}" ]; then
        echo "Hyprland config errors:"
        echo "$errs"
    else
        echo "Hyprland reloaded, no config errors."
    fi
}

# "<path under ~/.config/hypr>|<repo path>" for every file live mode links.
live_links() {
    echo "hyprland.lua|$src/hyprland.lua"
    echo "scripts|$src/scripts"
    echo "hyprpaper.conf|$src/hyprpaper.conf" # read when hyprpaper (re)starts
    for f in "$repo/$src"/configs/*.lua; do
        echo "configs/${f##*/}|$src/configs/${f##*/}"
    done
    if [ -f "$repo/$hostfile" ]; then echo "host.lua|$hostfile"; fi
}

dev() {
    mkdir -p "$hypr/configs"
    while IFS='|' read -r rel path; do
        ln -sfnT "$repo/$path" "$hypr/$rel"
    done < <(live_links)
    echo "Live mode: ~/.config/hypr now reads from $repo."
    echo "Edit $src/ or $hostfile; every save reloads Hyprland."
    reload
}

# Put back the built links. Links into the repo with no built counterpart
# (files added while live) are removed.
off() {
    local quiet=${1:-} link rel
    is_live || { [ -n "$quiet" ] || echo "Already on the built config."; return 0; }
    while IFS= read -r -d '' link; do
        [[ $(readlink "$link") == "$repo"/* ]] || continue
        rel=${link#"$hypr"/}
        if [ -e "$built/.config/hypr/$rel" ]; then
            ln -sfnT "$built/.config/hypr/$rel" "$link"
        else
            rm "$link"
        fi
    done < <(find "$hypr" -maxdepth 2 -type l -print0)
    echo "Back on the built config (repo edits kept; 'just rebuild' makes them permanent)."
}

status() {
    if is_live; then echo "Mode: live (reading from the repo)"; else echo "Mode: built"; fi
    local changes
    changes=$(git -C "$repo" status --short -- "${paths[@]}")
    if [ -n "$changes" ]; then
        echo "Uncommitted Hyprland edits:"
        echo "$changes"
        if grep -q '^??' <<<"$changes"; then
            echo "(?? = untracked: 'git add' them, or the rebuild won't see them)"
        fi
    else
        echo "No uncommitted Hyprland edits."
    fi
    if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
        local errs
        errs=$(hyprctl configerrors)
        [ -z "${errs//[[:space:]]/}" ] || { echo "Hyprland config errors:"; echo "$errs"; }
    fi
}

revert() {
    local tracked
    tracked=$(git -C "$repo" status --short --untracked-files=no -- "${paths[@]}")
    if [ -z "$tracked" ]; then
        echo "No uncommitted edits to tracked Hyprland files."
    else
        echo "$tracked"
        gum confirm "Discard these uncommitted Hyprland edits?" || exit 0
        git -C "$repo" restore --source=HEAD --staged --worktree -- "${paths[@]}"
        echo "Reverted to the last commit."
    fi
    local untracked
    untracked=$(git -C "$repo" ls-files --others --exclude-standard -- "${paths[@]}")
    [ -z "$untracked" ] || { echo "Untracked files left in place:"; echo "$untracked"; }
    if is_live; then reload; fi
}

case "${1:-status}" in
    dev) dev ;;
    off)
        was_live=$(is_live && echo 1 || true)
        off "${2:-}"
        if [ -n "$was_live" ] && [ "${2:-}" != --no-reload ]; then reload; fi
        ;;
    revert) revert ;;
    status) status ;;
    reload) reload ;;
    *) echo "usage: just hypr [dev|off|revert|status]" >&2; exit 1 ;;
esac
