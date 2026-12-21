#!/usr/bin/env bash
# Workspaces for the eww islands: prints a JSON list of the normal (non-special)
# workspaces, [{"id":1,"active":true}, ...], then again on every Hyprland
# workspace event.

emit() {
    local active
    active=$(hyprctl activeworkspace -j | jq '.id')
    hyprctl workspaces -j | jq -c --argjson a "${active:-0}" \
        '[.[] | select(.id > 0) | {id, active: (.id == $a)}] | sort_by(.id)'
}

emit
socat -u "UNIX-CONNECT:$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket2.sock" - |
    while read -r event; do
        case $event in
            workspace\>\>* | createworkspace\>\>* | destroyworkspace\>\>* | focusedmon\>\>* | moveworkspace\>\>*) emit ;;
        esac
    done
