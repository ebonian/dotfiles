#!/usr/bin/env bash
# SUPER+B: show or hide the top islands (eww). Hyprland slides them in and out
# through the top edge (layer rule "islands" in configs/rules.lua). The stats
# island marks "on": the workspaces island also flashes by itself on workspace
# switches while the islands are off (eww scripts/ws-flash.sh), and the top
# corners peek their own island (eww scripts/peek.sh; a peek isn't "on").
open() { eww active-windows | grep -q "^$1:"; }
peek=$HOME/.config/eww/scripts/peek.sh

if "$peek" on; then
    eww close islands_left islands_workspaces islands_stats
    # an open panel (sound, Wi-Fi, session) hangs off the islands; it goes too
    "$HOME/.config/eww/scripts/panel.sh" close
    # closing under the pointer sends no hover-lost; start collapsed next time
    eww update left_hover=false
else
    # a peeked corner island stays, now as part of the shown islands
    "$peek" pin
    # one may already be up (a flash, a peek); re-opening it would slide it again
    ws=()
    for w in islands_workspaces islands_left islands_stats; do
        open "$w" || ws+=("$w")
    done
    ((${#ws[@]})) && eww open-many "${ws[@]}"
fi
