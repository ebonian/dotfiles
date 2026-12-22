#!/usr/bin/env bash
# Volume / brightness keys:
#   level.sh volume|brightness up|down     press (the binds are `repeating`)
#   level.sh release volume|brightness     key release
# A tap snaps to the 5% grid; a hold accelerates from 1% to 6% per repeat.

TAP=5        # % for a single press (and the grid taps snap to)
START=1      # % for the first repeat
GROWTH=1.2   # step multiplier per repeat
MAX=6        # % cap per repeat

# A call while the key's mark exists is a repeat; the release bind clears it.
# Marks older than 1s are stale (lost release).
state=${XDG_RUNTIME_DIR:-/tmp}/hypr-level-$2
now=$(($(date +%s%N) / 1000000))

if [[ $1 == release ]]; then
    [[ $2 =~ ^(volume|brightness)$ ]] && rm -f "$state"
    exit 0
fi

kind=$1 dir=$2
state=${XDG_RUNTIME_DIR:-/tmp}/hypr-level-$kind
[[ $kind =~ ^(volume|brightness)$ && $dir =~ ^(up|down)$ ]] || {
    echo "usage: $0 volume|brightness up|down | release volume|brightness" >&2
    exit 1
}

exec 9>"$state.lock"
flock 9
read -r last count dirlast 2>/dev/null <"$state"
if [[ -n $last && $dirlast == "$dir" ]] && ((now - last < 1000)); then
    count=$((count + 1))
    step=$(awk -v s="$START" -v g="$GROWTH" -v n="$count" -v m="$MAX" \
        'BEGIN { v = s * g ^ (n - 1); if (v > m) v = m; printf "%d", v + 0.5 }')
else
    count=0
    step=$TAP
fi
echo "$now $count $dir" >"$state"

sink=@DEFAULT_AUDIO_SINK@
dev='amdgpu_bl*' # not NVIDIA's phantom nvidia_0
if [[ $kind == volume ]]; then
    cur=$(wpctl get-volume "$sink" | awk '{ printf "%d", $2 * 100 + 0.5 }')
    low=0
else
    cur=$(brightnessctl -d "$dev" -m | cut -d, -f4 | tr -d %)
    low=1 # never fully dark
fi

if ((count == 0)); then
    if [[ $dir == up ]]; then
        new=$(((cur / TAP + 1) * TAP))
    else
        new=$((((cur + TAP - 1) / TAP - 1) * TAP))
    fi
elif [[ $dir == up ]]; then
    new=$((cur + step))
else
    new=$((cur - step))
fi
((new < low)) && new=$low
((new > 100)) && new=100

if [[ $kind == volume ]]; then
    [[ $dir == up ]] && wpctl set-mute "$sink" 0
    wpctl set-volume "$sink" "${new}%"
else
    brightnessctl -q -d "$dev" set "${new}%"
fi

flock -u 9
"$HOME/.config/eww/scripts/osd.sh" "$kind" >/dev/null 2>&1 &
