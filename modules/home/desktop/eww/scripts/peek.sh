#!/usr/bin/env bash
# Hot corners. While the islands are hidden (SUPER+B off), resting the pointer
# in the top-left or top-right corner of the screen slides in just that
# corner's island: left = session button and load, right = stats. It slides
# away again a moment after the pointer has left both the corner and the
# island, but not while one of its panels is open. The corners are tiny
# transparent eww windows (peek_left / peek_right in eww.yuck).
#   peek.sh left|right   a corner was hovered
#   peek.sh on           exit 0 if the islands are on (SUPER+B), not just peeked
#   peek.sh pin          SUPER+B is turning the islands on: keep what's peeked
#
# A peek is a detached watcher whose pid sits in $XDG_RUNTIME_DIR/eww-peek-SIDE
# (detached because eww kills an onhover command after 200ms). The right island
# is also the "islands on" marker for bar.sh / ws-flash.sh / osd.sh, so a
# peeked right island doesn't count: on = islands_stats open and not peeked.
DWELL=0.15 # resting time in the corner, so flicking past it does nothing
GRACE=0.6  # seconds after the pointer leaves corner and island
TICK=0.2

run=${XDG_RUNTIME_DIR:-/tmp}

open() { eww active-windows | grep -q "^$1:"; }
peeking() {
    local pid
    pid=$(cat "$run/eww-peek-$1" 2>/dev/null) && kill -0 "$pid" 2>/dev/null
}

# Is the pointer near SIDE's corner? "corner" = within a few px of it;
# "island" = anywhere from the corner to the island's far edge, so moving from
# the corner onto the island keeps it. The island's live geometry comes from
# Hyprland; before it's mapped, only the corner counts.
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
        right) win=islands_stats panels='^panel_(sound|network):' ;;
    esac
    state=$run/eww-peek-$side

    sleep "$DWELL"
    near "$side" corner || exit 0
    peeking "$side" && exit 0
    open "$win" && exit 0 # islands on (or this island up some other way)
    rm -f "$state"        # a dead watcher's
    (set -C && echo $$ >"$state") 2>/dev/null || exit 0

    eww open "$win"
    while :; do
        sleep "$TICK"
        # pinned by SUPER+B (or taken over): leave the island up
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
