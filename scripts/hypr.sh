#!/usr/bin/env bash
# Try Hyprland (and eww top-island) config edits live, without a rebuild.
#
#   just hypr dev      point ~/.config/hypr and ~/.config/eww at this repo's
#                      files: every save reloads Hyprland at once; after
#                      an eww edit run `just hypr reload`
#   just hypr off      back to the built config (your repo edits are kept)
#   just hypr revert   throw away uncommitted Hyprland edits in the repo
#   just hypr status   (default) mode, edited files, config errors
#   just rebuild       makes the edits permanent; it leaves live mode first
#
# Live mode swaps home-manager's links for links into the repo. Those files are
# marked `force` in modules/home/desktop/{hyprland,eww}.nix, so a plain
# `nixos-rebuild switch` replaces the swapped links too. They aren't flagged
# as collisions.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
host=$(hostname)
src=modules/home/desktop/hyprland
hostfile=hosts/$host/hyprland.lua
ewwsrc=modules/home/desktop/eww
hypr=$HOME/.config/hypr
eww=$HOME/.config/eww
# The active home-manager generation's files: what the built links point at.
built=$(readlink -f "$HOME/.local/state/home-manager/gcroots/current-home/home-files")

paths=("$src" "$ewwsrc")
[ -f "$repo/$hostfile" ] && paths+=("$hostfile")

is_live() { [[ $(readlink "$hypr/hyprland.lua" 2>/dev/null) == "$repo"/* ]]; }

reload() {
    [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] || return 0
    hyprctl reload >/dev/null
    # eww doesn't notice links being retargeted; reload it too if it's running
    if eww ping >/dev/null 2>&1; then eww reload >/dev/null 2>&1 || true; fi
    local errs
    errs=$(hyprctl configerrors)
    if [ -n "${errs//[[:space:]]/}" ]; then
        echo "Hyprland config errors:"
        echo "$errs"
    else
        echo "Hyprland reloaded, no config errors."
    fi
}

# "<path under ~>|<repo path>" for every file live mode links.
live_links() {
    echo ".config/hypr/hyprland.lua|$src/hyprland.lua"
    echo ".config/hypr/scripts|$src/scripts"
    echo ".config/hypr/hyprpaper.conf|$src/hyprpaper.conf" # read when hyprpaper (re)starts
    for f in "$repo/$src"/configs/*.lua; do
        echo ".config/hypr/configs/${f##*/}|$src/configs/${f##*/}"
    done
    if [ -f "$repo/$hostfile" ]; then echo ".config/hypr/host.lua|$hostfile"; fi
    # eww's files are linked one by one (home-manager links them that way, so
    # its scripts/ is a real directory).
    for f in "$repo/$ewwsrc"/eww.* "$repo/$ewwsrc"/scripts/*; do
        [ -f "$f" ] || continue
        echo ".config/eww/${f#"$repo/$ewwsrc"/}|${f#"$repo"/}"
    done
}

dev() {
    while IFS='|' read -r rel path; do
        mkdir -p "$(dirname "$HOME/$rel")"
        ln -sfnT "$repo/$path" "$HOME/$rel"
    done < <(live_links)
    echo "Live mode: ~/.config/hypr and ~/.config/eww now read from $repo."
    echo "Edit $src/, $ewwsrc/ or $hostfile; every save reloads Hyprland."
    echo "eww doesn't see saves through these links: run 'just hypr reload' after an eww edit."
    reload
}

# Put back the built links. Links into the repo with no built counterpart
# (files added while live) are removed.
off() {
    local quiet=${1:-} link rel
    is_live || { [ -n "$quiet" ] || echo "Already on the built config."; return 0; }
    while IFS= read -r -d '' link; do
        [[ $(readlink "$link") == "$repo"/* ]] || continue
        rel=${link#"$HOME"/}
        if [ -e "$built/$rel" ]; then
            ln -sfnT "$built/$rel" "$link"
        else
            rm "$link"
        fi
    done < <(find "$hypr" "$eww" -maxdepth 2 -type l -print0 2>/dev/null)
    echo "Back on the built config (repo edits kept; 'just rebuild' makes them permanent)."
}

status() {
    if is_live; then echo "Mode: live (reading from the repo)"; else echo "Mode: built"; fi
    local changes
    changes=$(git -C "$repo" status --short -- "${paths[@]}")
    if [ -n "$changes" ]; then
        echo "Uncommitted Hyprland / eww edits:"
        echo "$changes"
        if grep -q '^??' <<<"$changes"; then
            echo "(?? = untracked: 'git add' them, or the rebuild won't see them)"
        fi
    else
        echo "No uncommitted Hyprland / eww edits."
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
        echo "No uncommitted edits to tracked Hyprland / eww files."
    else
        echo "$tracked"
        gum confirm "Discard these uncommitted Hyprland / eww edits?" || exit 0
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
    *) echo "usage: just hypr [dev|off|revert|status|reload]" >&2; exit 1 ;;
esac
