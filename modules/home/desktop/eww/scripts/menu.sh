#!/usr/bin/env bash
# Keyboard menus over the dimmed backdrop: power (SUPER+P), display (SUPER+SHIFT+P).
#   menu.sh open power|display   toggle
#   menu.sh key left|right|up|down|enter|escape   from Hyprland's "menu" submap
#   menu.sh pick N               power: tile N clicked
#   menu.sh set mode|side VALUE  display: an option clicked
#   menu.sh apply                display: Apply clicked
#   menu.sh close
# State: $XDG_RUNTIME_DIR/eww-menu.json, mirrored into menu_power / menu_disp.

# eww kills click commands after 200ms, so re-run detached.
# EWW_DETACHED keeps nested calls in order.
[[ -n $EWW_DETACHED ]] || EWW_DETACHED=1 exec setsid -f "$0" "$@"

dir=$(dirname "$0")
run=${XDG_RUNTIME_DIR:-/tmp}
state=$run/eww-menu.json

# keys come faster than this runs: one at a time
exec 9>"$run/eww-menu.lock"
flock 9

POWER=(lock logout reboot poweroff)
MODES=(laptop mirror extend external)
SIDES=(left above right below)

get() { jq -r "$1" "$state" 2>/dev/null; }
save() { printf '%s\n' "$1" >"$state"; }
submap() { hyprctl dispatch "hl.dsp.submap(\"$1\")" >/dev/null; }

close() {
    local w ws=() all
    all=$(eww active-windows)
    for w in power_menu display_menu power_dialog dialog_backdrop; do
        grep -q "^$w:" <<<"$all" && ws+=("$w")
    done
    ((${#ws[@]})) && eww close "${ws[@]}"
    eww update power_ask= >/dev/null
    rm -f "$state"
    submap reset
}

open_menu() {
    local kind=$1 cur all disp
    cur=$(get .menu)
    if [[ $cur == "$kind" ]]; then
        close
        return
    fi
    "$dir/panel.sh" close

    case $kind in
        power)
            save '{"menu":"power","power":0}'
            eww update menu_power=0
            ;;
        display)
            disp=$("$dir/displays.sh" probe | jq -c '. + {row: 0}') || return
            save "$(jq -cn --argjson d "$disp" '{menu: "display", disp: $d}')"
            eww update menu_disp="$disp"
            ;;
        *) return ;;
    esac

    # close the other menu / session dialog
    all=$(eww active-windows)
    local w ws=()
    for w in power_menu display_menu power_dialog; do
        [[ $w == "${kind}_menu" ]] && continue
        grep -q "^$w:" <<<"$all" && ws+=("$w")
    done
    ((${#ws[@]})) && eww close "${ws[@]}"
    eww update power_ask= >/dev/null

    # the bar strip pushes it 38px down
    if ! grep -q "^dialog_backdrop:" <<<"$all"; then
        if grep -q "^bar_strip:" <<<"$all"; then
            eww open dialog_backdrop --pos 0x-38
        else
            eww open dialog_backdrop
        fi
    fi
    eww open "${kind}_menu"
    submap menu
}

index_of() {
    local want=$1 i=0
    shift
    for v in "$@"; do
        [[ $v == "$want" ]] && echo "$i" && return
        ((i++))
    done
    echo 0
}

clamp() { (($1 < 0)) && echo 0 || { (($1 > $2)) && echo "$2" || echo "$1"; }; }

power_set() {
    save "$(jq -c --argjson n "$1" '.power = $n' "$state")"
    eww update menu_power="$1"
}

power_key() {
    local sel
    sel=$(get .power)
    case $1 in
        left | up) power_set "$(clamp $((sel - 1)) 3)" ;;
        right | down) power_set "$(clamp $((sel + 1)) 3)" ;;
        enter) power_run "$sel" ;;
    esac
}

power_run() {
    local action=${POWER[$1]}
    [[ -n $action ]] || return
    close
    "$dir/power.sh" run "$action"
}

disp_save() {
    save "$(jq -c --argjson d "$1" '.disp = $d' "$state")"
    eww update menu_disp="$1"
}

disp_key() {
    local d row mode side ext i
    d=$(jq -c .disp "$state")
    row=$(jq -r .row <<<"$d")
    mode=$(jq -r .mode <<<"$d")
    side=$(jq -r .side <<<"$d")
    ext=$(jq -r .ext <<<"$d")

    case $1 in
        up) row=0 ;;
        down) [[ $mode == extend ]] && row=1 ;;
        left | right)
            local step=1
            [[ $1 == left ]] && step=-1
            if ((row == 0)); then
                [[ -n $ext ]] || return
                i=$(index_of "$mode" "${MODES[@]}")
                mode=${MODES[$(clamp $((i + step)) 3)]}
            else
                i=$(index_of "$side" "${SIDES[@]}")
                side=${SIDES[$(clamp $((i + step)) 3)]}
            fi
            ;;
        enter)
            disp_apply
            return
            ;;
    esac
    [[ $mode == extend ]] || row=0
    disp_save "$(jq -c --argjson row "$row" --arg mode "$mode" --arg side "$side" \
        '.row = $row | .mode = $mode | .side = $side' <<<"$d")"
}

disp_set() {
    local d
    d=$(jq -c .disp "$state")
    case $1 in
        mode)
            [[ " ${MODES[*]} " == *" $2 "* ]] || return
            [[ $2 == laptop || -n $(jq -r .ext <<<"$d") ]] || return
            d=$(jq -c --arg v "$2" '.mode = $v | .row = 0' <<<"$d")
            ;;
        side)
            [[ " ${SIDES[*]} " == *" $2 "* ]] || return
            [[ $(jq -r .mode <<<"$d") == extend ]] || return
            d=$(jq -c --arg v "$2" '.side = $v | .row = 1' <<<"$d")
            ;;
        *) return ;;
    esac
    disp_save "$d"
}

disp_apply() {
    local mode side ext
    mode=$(get .disp.mode)
    side=$(get .disp.side)
    ext=$(get .disp.ext)
    close
    # no external: laptop-only is already on
    [[ -n $ext ]] || return
    "$dir/displays.sh" apply "$mode" "$side"
}

case $1 in
    open) open_menu "$2" ;;
    close) close ;;
    key)
        case $(get .menu) in
            power) [[ $2 == escape ]] && close || power_key "$2" ;;
            display) [[ $2 == escape ]] && close || disp_key "$2" ;;
            *) close ;; # stray submap with no menu
        esac
        ;;
    pick) [[ $(get .menu) == power && $2 =~ ^[0-3]$ ]] && power_run "$2" ;;
    set) [[ $(get .menu) == display ]] && disp_set "$2" "$3" ;;
    apply) [[ $(get .menu) == display ]] && disp_apply ;;
    *)
        echo "usage: $0 open power|display | key KEY | pick N | set mode|side VALUE | apply | close" >&2
        exit 1
        ;;
esac
