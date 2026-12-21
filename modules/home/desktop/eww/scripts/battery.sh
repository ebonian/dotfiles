#!/usr/bin/env bash
# First battery for the eww islands: {"capacity":72,"status":"Discharging"}
for bat in /sys/class/power_supply/BAT*; do
    [ -r "$bat/capacity" ] || continue
    printf '{"capacity":%d,"status":"%s"}\n' "$(<"$bat/capacity")" "$(<"$bat/status")"
    exit 0
done
echo '{"capacity":0,"status":"Unknown"}'
