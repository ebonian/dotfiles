#!/usr/bin/env bash
# Block while the pointer is on the workspaces island, then a short grace.
# Polls hyprctl: enter/leave events go missing when the island slides under the pointer.
GRACE=0.8

# the workspaces island is the "indicator" layer
on_island() {
    jq -en \
        --argjson c "$(hyprctl -j cursorpos)" \
        --argjson l "$(hyprctl -j layers)" '
      [$l[].levels[][] | select(.namespace == "indicator")][0] as $i
      | $i != null and $c.x >= $i.x and $c.x < $i.x + $i.w and $c.y >= $i.y and $c.y < $i.y + $i.h' \
        >/dev/null 2>&1
}

hovered=false
for _ in $(seq 1 200); do # at most a minute
    on_island || break
    hovered=true
    sleep 0.3
done
$hovered && sleep "$GRACE"
exit 0
