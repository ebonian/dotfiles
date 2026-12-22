#!/usr/bin/env bash
# Time and battery line under the lock screen's password (hyprlock.conf)
line=$(date +%H:%M)
for bat in /sys/class/power_supply/BAT*; do
    [ -r "$bat/capacity" ] || continue
    cap=$(<"$bat/capacity")
    status=$(<"$bat/status")
    if [[ $status == Charging ]]; then
        icon="󰂄"
    elif ((cap < 20)); then icon="󰁺"
    elif ((cap < 40)); then icon="󰁼"
    elif ((cap < 60)); then icon="󰁾"
    elif ((cap < 80)); then icon="󰂀"
    else icon="󰁹"; fi
    bat_text="$icon $cap%"
    [[ $status != Charging ]] && ((cap <= 15)) && bat_text="<span foreground=\"#f53c3c\">$bat_text</span>"
    line+="   $bat_text"
    break
done
echo "$line"
