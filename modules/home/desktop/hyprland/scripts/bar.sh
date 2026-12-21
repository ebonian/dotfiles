#!/usr/bin/env bash
# SUPER+B: show or hide the top islands (eww). Hyprland slides them in and out
# through the top edge (layer rule "islands" in configs/rules.lua). The stats
# island marks "on": the workspaces island also flashes by itself on workspace
# switches while the islands are off (eww scripts/ws-flash.sh).
open() { eww active-windows | grep -q "^$1:"; }

if open islands_stats; then
    eww close islands_left islands_workspaces islands_stats
    # an open panel (sound, Wi-Fi, session) hangs off the islands; it goes too
    "$HOME/.config/eww/scripts/panel.sh" close
    # closing under the pointer sends no hover-lost; start collapsed next time
    eww update left_hover=false
else
    # the workspaces island may already be up from a flash; don't re-open it
    open islands_workspaces || eww open islands_workspaces
    eww open-many islands_left islands_stats
fi
