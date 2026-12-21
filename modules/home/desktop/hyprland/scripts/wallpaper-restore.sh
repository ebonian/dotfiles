#!/usr/bin/env bash

# File to store the current wallpaper path
WALLPAPER_CACHE="$HOME/.cache/hyprpaper_current_wallpaper"

# Check if a saved wallpaper exists
if [ ! -f "$WALLPAPER_CACHE" ]; then
    # No saved wallpaper, exit silently
    exit 0
fi

# Read the saved wallpaper path
SELECTED_WALL=$(cat "$WALLPAPER_CACHE")

# Check if the wallpaper file still exists
if [ ! -f "$SELECTED_WALL" ]; then
    # Wallpaper file no longer exists, remove cache
    rm -f "$WALLPAPER_CACHE"
    exit 0
fi

# hyprpaper is launched at the same moment as this script, so its IPC socket
# may not be up yet (a fixed short sleep lost that race on Hyprland 0.57).
# Retry for up to ~10s until monitors are known and every one accepts the
# wallpaper (preloading is automatic in hyprpaper 0.8+).
for _ in $(seq 40); do
    mapfile -t MONITORS < <(hyprctl monitors -j 2>/dev/null | jq -r '.[].name' 2>/dev/null)
    if [ "${#MONITORS[@]}" -gt 0 ]; then
        ok=1
        for MON in "${MONITORS[@]}"; do
            hyprctl hyprpaper wallpaper "$MON,$SELECTED_WALL" >/dev/null 2>&1 || { ok=0; break; }
        done
        [ "$ok" = 1 ] && break
    fi
    sleep 0.25
done

