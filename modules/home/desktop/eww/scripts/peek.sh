#!/usr/bin/env bash
# Hot corners: with the islands hidden, resting in a top corner slides in that
# corner's island until the pointer leaves it (and no panel of it is open).
#   peek.sh left|right   a corner was hovered
#   peek.sh on           exit 0 if the islands are on (SUPER+B), not just peeked
#   peek.sh pin          SUPER+B is turning the islands on: keep what's peeked
# The watcher runs detached (eww kills onhover commands after 200ms), pid in
# $XDG_RUNTIME_DIR/eww-peek-SIDE. islands_stats marks "islands on", so a peeked one doesn't count.
DWELL=0.15 # resting time in the corner, so flicking past it does nothing
GRACE=0.6  # seconds after the pointer leaves corner and island
TICK=0.2

run=${XDG_RUNTIME_DIR:-/tmp}

open() { eww active-windows | grep -q "^$1:"; }
peeking() {
    local pid
    pid=$(cat "$run/eww-peek-$1" 2>/dev/null) && kill -0 "$pid" 2>/dev/null
}

# near SIDE corner|island: "island" spans from the corner to the island's far
# edge, so moving onto it keeps it; before it's mapped only the corner counts.
near() {
    jq -en --arg side "$1" --arg what "$2" \
        --argjson c "$(hyprctl -j cursorpos)" \
        --argjson l "$(hyprctl -j layers)" \
        --argjson m "$(hyprctl -j monitors)" '
      $m[0] as $mon
      | ($mon.x + $mon.width / $mon.scale) as $right
      | [$l[].levels[][] | select(.namespace == "islands")] as $is
      | if $side == "left" then
          ([$is[] | select(.x - $mon.x < 40)][0]) as $i
          | (if $what == "island" and $i != null then $i.x + $i.w + 4 else $mon.x + 8 end) as $xmax
          | (if $what == "island" and $i != null then $i.y + $i.h + 4 else $mon.y + 8 end) as $ymax
          | $c.x >= $mon.x and $c.x < $xmax and $c.y >= $mon.y and $c.y < $ymax
        else
          ([$is[] | select($right - (.x + .w) < 40)][0]) as $i
          | (if $what == "island" and $i != null then $i.x - 4 else $right - 8 end) as $xmin
          | (if $what == "island" and $i != null then $i.y + $i.h + 4 else $mon.y + 8 end) as $ymax
          | $c.x >= $xmin and $c.x < $right and $c.y >= $mon.y and $c.y < $ymax
        end' >/dev/null 2>&1
}

watcher() {
    local side=$1 win panels state idle=0
    case $side in
        left) win=islands_left panels='^panel_power:' ;;
        right) win=islands_stats panels='^panel_(sound|network|vpn):' ;;
    esac
    state=$run/eww-peek-$side

    sleep "$DWELL"
    near "$side" corner || exit 0
    peeking "$side" && exit 0
    open "$win" && exit 0
    rm -f "$state" # a dead watcher's
    (set -C && echo $$ >"$state") 2>/dev/null || exit 0

    eww open "$win"
    while :; do
        sleep "$TICK"
        # pinned by SUPER+B: leave the island up
        [[ $(cat "$state" 2>/dev/null) == "$$" ]] || exit 0
        if near "$side" island || eww active-windows | grep -Eq "$panels"; then
            idle=0
        else
            idle=$(awk -v i="$idle" -v t="$TICK" 'BEGIN { print i + t }')
            awk -v i="$idle" -v g="$GRACE" 'BEGIN { exit !(i >= g) }' && break
        fi
    done

    [[ $(cat "$state" 2>/dev/null) == "$$" ]] || exit 0
    eww close "$win"
    # closing under the pointer sends no hover-lost; start collapsed next time
    [[ $side == left ]] && eww update left_hover=false
    rm -f "$state"
}

case $1 in
    left | right) setsid -f "$0" watch "$1" >/dev/null 2>&1 ;;
    watch) watcher "$2" ;;
    on) open islands_stats && ! peeking right ;;
    pin) rm -f "$run/eww-peek-left" "$run/eww-peek-right" ;;
    *)
        echo "usage: $0 left|right|on|pin" >&2
        exit 1
        ;;
esac
