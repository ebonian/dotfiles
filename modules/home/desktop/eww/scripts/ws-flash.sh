#!/usr/bin/env bash
# Flash the workspaces island on a workspace switch or level key; it hides once
# switching stops and the pointer is off it. --pos puts it on the bar strip.
SHOW_FOR=1.5 # seconds after the last switch

open() { eww active-windows | grep -q "^$1:"; }

if ! open islands_workspaces; then
    if open bar_strip; then
        eww open islands_workspaces --pos 0x-34
    else
        eww open islands_workspaces
    fi
fi

# Debounce: only the newest switch's timer closes the island.
stamp=${XDG_RUNTIME_DIR:-/tmp}/eww-ws-flash
token=$$-$(date +%s%N)
echo "$token" >"$stamp"
sleep "$SHOW_FOR"
"$(dirname "$0")/hover-wait.sh"
[ "$(cat "$stamp" 2>/dev/null)" = "$token" ] || exit 0
! open islands_workspaces || eww close islands_workspaces
