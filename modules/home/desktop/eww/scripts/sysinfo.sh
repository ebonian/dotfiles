#!/usr/bin/env bash
# Extra stats for the left island, polled only while it's hovered.
# Anything this machine lacks comes out empty / 0, and its stat hides.

# dGPU power state and graphics mode
gpu=$(supergfxctl -S 2>/dev/null)
gfx=$(supergfxctl -g 2>/dev/null)

profile=$(cat /sys/firmware/acpi/platform_profile 2>/dev/null)

# watts = µA × µV; power_now is empty here
watts=0 charging=false
for bat in /sys/class/power_supply/BAT*; do
    [ -r "$bat/current_now" ] || continue
    watts=$(awk -v i="$(<"$bat/current_now")" -v v="$(<"$bat/voltage_now")" \
        'BEGIN { printf "%.1f", (i < 0 ? -i : i) * v / 1e12 }')
    [[ $(<"$bat/status") == Charging ]] && charging=true
    break
done

# fastest fan, plus all of them for the tooltip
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
