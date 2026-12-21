#!/usr/bin/env bash

# Focus Obsidian if running, otherwise launch it

if hyprctl clients -j | jq -e '.[] | select(.class == "obsidian")' > /dev/null 2>&1; then
    # Hyprland 0.55+: hyprctl dispatch takes a Lua dispatcher expression
    hyprctl dispatch 'hl.dsp.focus({ window = "class:obsidian" })'
else
    obsidian &
fi
