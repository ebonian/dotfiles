#!/usr/bin/env bash
# Dropdown panels under the islands, one at a time.
#   panel.sh sound|network|vpn|power   toggle that panel
#   panel.sh close                     close whichever is open
# A transparent full-screen panel_closer underneath closes it on an outside click.

# eww kills click commands after 200ms, so re-run detached.
# EWW_DETACHED keeps nested calls in order.
[[ -n $EWW_DETACHED ]] || EWW_DETACHED=1 exec setsid -f "$0" "$@"

open=$(eww active-windows)
is_open() { grep -q "^$1:" <<<"$open"; }

close_all() {
    local w ws=()
    for w in panel_sound panel_network panel_vpn panel_power panel_closer; do
        is_open "$w" && ws+=("$w")
    done
    ((${#ws[@]})) && eww close "${ws[@]}"
    eww update net_pw_for= net_error= known_open=false vpn_error= >/dev/null 2>&1
}

case $1 in
    close) close_all ;;
    sound | network | vpn | power)
        if is_open "panel_$1"; then
            close_all
        else
            close_all
            # the bar strip pushes everything 38px down
            if is_open bar_strip; then
                eww open panel_closer --pos 0x-38
                eww open "panel_$1" --pos 8x4
            else
                eww open panel_closer
                eww open "panel_$1"
            fi
        fi
        ;;
    *)
        echo "usage: $0 sound|network|vpn|power|close" >&2
        exit 1
        ;;
esac
