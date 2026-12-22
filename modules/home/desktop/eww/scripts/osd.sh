#!/usr/bin/env bash
# Level indicator in the workspaces island, run by keybinds.lua after a level key.
#   osd.sh volume|mic|brightness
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
        # pin the AMD backlight; nvidia_0 would be brightnessctl's default
        level=$(brightnessctl -d 'amdgpu_bl*' -m | cut -d, -f4 | tr -d %)
        muted=false
        ;;
    *)
        echo "usage: $0 volume|mic|brightness" >&2
        exit 1
        ;;
esac

eww update osd="{\"kind\":\"$1\",\"level\":${level:-0},\"muted\":$muted}"

# Debounce: only the newest press's timer puts the stars back.
stamp=${XDG_RUNTIME_DIR:-/tmp}/eww-osd
token=$$-$(date +%s%N)
echo "$token" >"$stamp"

"$(dirname "$0")/ws-flash.sh" &
sleep "$SHOW_FOR"
"$(dirname "$0")/hover-wait.sh"
[[ $(cat "$stamp" 2>/dev/null) == "$token" ]] || exit 0
# swap back only once the island has slid away
sleep 0.5
eww update osd='{"kind":"","level":0,"muted":false}'
