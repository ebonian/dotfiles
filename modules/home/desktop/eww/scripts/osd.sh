#!/usr/bin/env bash
# On-screen indicator for the volume / mic / brightness keys (hypr
# configs/keybinds.lua runs this right after changing the level).
#   osd.sh volume|mic|brightness
# The workspaces island briefly turns into the indicator (icon, bar, level),
# then back into the workspace stars. With the islands hidden (SUPER+B off) it
# slides in for the moment, the same way a workspace switch does (ws-flash.sh).
# It stays while the pointer is over it (scripts/hover-wait.sh), and its bar
# can be dragged (scripts/osd-set.sh).
SHOW_FOR=1.5 # seconds after the last key press

case $1 in
    volume | mic)
        [[ $1 == volume ]] && dev=@DEFAULT_AUDIO_SINK@ || dev=@DEFAULT_AUDIO_SOURCE@
        out=$(wpctl get-volume "$dev" 2>/dev/null) || exit 0
        level=$(awk '{ printf "%d", $2 * 100 + 0.5 }' <<<"$out")
        muted=false
        [[ $out == *MUTED* ]] && muted=true
        ;;
    brightness)
        # the AMD panel backlight, as in hypr scripts/brightness.sh
        level=$(brightnessctl -d 'amdgpu_bl*' -m | cut -d, -f4 | tr -d %)
        muted=false
        ;;
    *)
        echo "usage: $0 volume|mic|brightness" >&2
        exit 1
        ;;
esac

eww update osd="{\"kind\":\"$1\",\"level\":${level:-0},\"muted\":$muted}"

open() { eww active-windows | grep -q "^$1:"; }
bar_on=false
open islands_stats && bar_on=true

# Debounce: only the newest press's timer puts the stars back.
stamp=${XDG_RUNTIME_DIR:-/tmp}/eww-osd
token=$$-$(date +%s%N)
echo "$token" >"$stamp"

# ws-flash opens the island (when hidden) and hides it again after the same
# delay and the same wait for the pointer to leave.
$bar_on || "$(dirname "$0")/ws-flash.sh" &
sleep "$SHOW_FOR"
"$(dirname "$0")/hover-wait.sh"
[[ $(cat "$stamp" 2>/dev/null) == "$token" ]] || exit 0
# swap back only once the island has slid away
$bar_on || sleep 0.5
eww update osd='{"kind":"","level":0,"muted":false}'
