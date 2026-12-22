#!/usr/bin/env bash

WALLPAPER_CACHE="$HOME/.cache/hyprpaper_current_wallpaper"

if [ ! -f "$WALLPAPER_CACHE" ]; then
    exit 0
fi

SELECTED_WALL=$(cat "$WALLPAPER_CACHE")

if [ ! -f "$SELECTED_WALL" ]; then
    rm -f "$WALLPAPER_CACHE"
    exit 0
fi

# hyprpaper starts at the same time, so its IPC may not be up yet: retry for ~10s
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

