#!/usr/bin/env bash
# SUPER+B: show or hide the top bar (eww).
#   bar.sh [toggle|show|hide]
#   bar.sh refresh    re-pin the islands after eww reloaded them
run=${XDG_RUNTIME_DIR:-/tmp}

exec 9>"$run/eww-bar.lock"
flock 9

ISLANDS=(islands_left islands_stats)
PANELS=(panel_sound panel_network panel_vpn panel_power panel_closer)
# 4px down on the strip, less the 38px it pushes them
declare -A PINNED=([islands_left]=8x-34 [islands_stats]=8x-34)

# eww's open windows, read once (each eww call costs ~10ms)
ALL=
is_open() { grep -q "^$1:" <<<"$ALL"; }
close_open() {
    local w ws=()
    for w in "$@"; do is_open "$w" && ws+=("$w"); done
    ((${#ws[@]})) && eww close "${ws[@]}"
}

# bar: use BAR_MOTION for one transition; normal: switch back
motion() {
    local m=MOTION fin fout
    if [[ $1 == bar ]]; then
        m=BAR_MOTION
        fin='enabled = false'
        fout='enabled = true, speed = BAR_MOTION.speed, bezier = "opaqueToEnd"'
    else
        fin='enabled = true, speed = MOTION.speed, bezier = MOTION.bezier'
        fout=$fin
    fi
    local wm=$m
    [[ $m == MOTION ]] && wm=WINDOW_MOTION
    local leaf cmds="hl.animation({ leaf = 'fadeLayersIn', $fin })
        hl.animation({ leaf = 'fadeLayersOut', $fout })
        hl.animation({ leaf = 'windowsMove', enabled = true, speed = $wm.speed, bezier = $wm.bezier })"
    for leaf in layersIn layersOut; do
        cmds+="
        hl.animation({ leaf = '$leaf', enabled = true, speed = $m.speed, bezier = $m.bezier })"
    done
    hyprctl eval "$cmds" >/dev/null
}

# Hyprland's speed is in tenths of a second
motion_time() {
    hyprctl repl 'return BAR_MOTION.speed' 2>/dev/null | awk '{ printf "%.2f", ($1 > 0 ? $1 : 5) / 10 }'
}

# the black underlay (bar_under) only behind windows: alone it shows as a band
has_windows() { jq -e '.windows > 0' "$run/eww-bar-ws.json" >/dev/null; }

prepare() {
    hyprctl -j activeworkspace >"$run/eww-bar-ws.json" &
    motion bar &
    ALL=$(eww active-windows)
    wait
}

show() {
    # a peeked island stays up, now as part of the bar
    rm -f "$run/eww-peek-left" "$run/eww-peek-right"
    is_open bar_strip && { motion normal; return; }
    local under=() w
    has_windows && under=(bar_under)
    # reopened at their strip positions
    close_open "${ISLANDS[@]}" islands_workspaces
    # the underlay first, or it can come a frame late
    ((${#under[@]})) && eww open bar_under
    for w in "${ISLANDS[@]}"; do
        eww open "$w" --pos "${PINNED[$w]}" &
    done
    eww open bar_strip &
    wait
    sleep "$(motion_time)"
    motion normal
    ((${#under[@]})) && eww close bar_under
}

hide() {
    is_open bar_strip || { motion normal; return; }
    local under=()
    has_windows && under=(bar_under)
    close_open "${PANELS[@]}" islands_workspaces
    ((${#under[@]})) && eww open bar_under
    # islands before the strip: without its room their --pos is off screen
    close_open "${ISLANDS[@]}" bar_strip
    sleep "$(motion_time)"
    motion normal
    ((${#under[@]})) && eww close bar_under
    # no hover-lost comes when closing under the pointer; reset panel state too
    eww update left_hover=false net_pw_for= net_error= known_open=false vpn_error=
}

case ${1:-toggle} in
    toggle | show | hide) prepare ;;
    *) ALL=$(eww active-windows) ;;
esac

case ${1:-toggle} in
    toggle) if is_open bar_strip; then hide; else show; fi ;;
    show) show ;;
    hide) hide ;;
    refresh)
        if is_open bar_strip; then
            close_open "${ISLANDS[@]}"
            for w in "${ISLANDS[@]}"; do eww open "$w" --pos "${PINNED[$w]}"; done
        fi
        ;;
    *)
        echo "usage: $0 [toggle|show|hide|refresh]" >&2
        exit 1
        ;;
esac
