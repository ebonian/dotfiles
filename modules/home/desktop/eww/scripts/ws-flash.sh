#!/usr/bin/env bash
# Run by Hyprland on every workspace switch (hl.on "workspace.active" in hypr
# configs/exec.lua; eww stops its own listeners while the islands are closed). While the islands are
# hidden (SUPER+B off), slide in just the workspaces island, then hide it again
# once switching has stopped for a moment and the pointer isn't on it. "Islands on"
# = islands_stats open, unless it's only peeked from its corner (peek.sh on).
SHOW_FOR=1.5 # seconds after the last switch

open() { eww active-windows | grep -q "^$1:"; }

"$(dirname "$0")/peek.sh" on && exit 0
open islands_workspaces || eww open islands_workspaces

# Debounce: only the newest switch's timer closes the island.
stamp=${XDG_RUNTIME_DIR:-/tmp}/eww-ws-flash
token=$$-$(date +%s%N)
echo "$token" >"$stamp"
sleep "$SHOW_FOR"
"$(dirname "$0")/hover-wait.sh" # not while the pointer is on it
[ "$(cat "$stamp" 2>/dev/null)" = "$token" ] || exit 0
"$(dirname "$0")/peek.sh" on || eww close islands_workspaces
