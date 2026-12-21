#!/usr/bin/env bash
# Dropdown panels under the islands (sound, network, power), one at a time.
#   panel.sh sound|network|power   toggle that panel
#   panel.sh close           close whichever is open
# A transparent full-screen layer (panel_closer) opens underneath the panel, so
# a click anywhere outside it closes the panel, like a popover.

open=$(eww active-windows)
is_open() { grep -q "^$1:" <<<"$open"; }

close_all() {
    local w ws=()
    for w in panel_sound panel_network panel_power panel_closer; do
        is_open "$w" && ws+=("$w")
    done
    ((${#ws[@]})) && eww close "${ws[@]}"
    eww update net_pw_for= net_error= known_open=false >/dev/null 2>&1
}

case $1 in
    close) close_all ;;
    sound | network | power)
        if is_open "panel_$1"; then
            close_all
        else
            close_all
            eww open panel_closer
            eww open "panel_$1"
        fi
        ;;
    *)
        echo "usage: $0 sound|network|power|close" >&2
        exit 1
        ;;
esac
