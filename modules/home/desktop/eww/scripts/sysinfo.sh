#!/usr/bin/env bash
# Extra load stats for the left island (defpoll, only while it's hovered):
#   {"gpu":"active","gfx":"Hybrid","profile":"performance",
#    "watts":17.4,"charging":true,"fan":3600,"fans":"2700 · 3000 · 3600"}
# Anything this machine doesn't have comes out empty / 0, and its stat hides.

# dGPU power state (active / suspended / off) and graphics mode, via supergfxctl
gpu=$(supergfxctl -S 2>/dev/null)
gfx=$(supergfxctl -g 2>/dev/null)

# platform profile: performance / balanced / quiet (low-power on some machines)
profile=$(cat /sys/firmware/acpi/platform_profile 2>/dev/null)

# battery power in watts: current (µA) × voltage (µV); power_now is empty here
watts=0 charging=false
for bat in /sys/class/power_supply/BAT*; do
    [ -r "$bat/current_now" ] || continue
    watts=$(awk -v i="$(<"$bat/current_now")" -v v="$(<"$bat/voltage_now")" \
        'BEGIN { printf "%.1f", (i < 0 ? -i : i) * v / 1e12 }')
    [[ $(<"$bat/status") == Charging ]] && charging=true
    break
done

# fans (the asus hwmon on this laptop): fastest one, and all of them for the tooltip
fan=0 fans=""
for h in /sys/class/hwmon/hwmon*; do
    compgen -G "$h/fan*_input" >/dev/null || continue
    for f in "$h"/fan*_input; do
        r=$(<"$f")
        ((r > fan)) && fan=$r
        fans+="${fans:+ · }$r"
    done
done

jq -nc --arg gpu "$gpu" --arg gfx "$gfx" --arg profile "$profile" \
    --argjson watts "$watts" --argjson charging "$charging" \
    --argjson fan "$fan" --arg fans "$fans" \
    '{$gpu, $gfx, $profile, $watts, $charging, $fan, $fans}'
