#!/usr/bin/env bash
# Wait while the pointer is on the workspaces island, then a short grace after
# it leaves (used by osd.sh and ws-flash.sh before they hide the island).
# Asks Hyprland where the pointer and the island actually are, instead of
# trusting enter/leave events: those go missing when the island slides in
# under a resting pointer or shrinks out from under it, which left it stuck.
GRACE=0.8

# the workspaces island is the "islands" layer centred on the monitor
on_island() {
    jq -en \
        --argjson c "$(hyprctl -j cursorpos)" \
        --argjson l "$(hyprctl -j layers)" \
        --argjson m "$(hyprctl -j monitors)" '
      ($m[0] | .x + .width / .scale / 2) as $mid
      | [$l[].levels[][] | select(.namespace == "islands" and ((.x + .w / 2 - $mid) | fabs) < 4)][0] as $i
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
