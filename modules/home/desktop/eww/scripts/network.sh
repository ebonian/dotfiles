#!/usr/bin/env bash
# NetworkManager glue for the eww islands and the Wi-Fi panel.
#
#   network.sh status        live JSON for the island (deflisten)
#   network.sh list          live Wi-Fi network list for the panel (deflisten;
#                            eww only runs it while the panel is open)
#   network.sh known         live list of saved Wi-Fi networks, in range or not
#                            (deflisten, also only while the panel is open)
#   network.sh connect N     join network N of the last list
#   network.sh up N          bring up saved network N of the last known list
#   network.sh connect-pw    join the network waiting for a password; the
#                            password comes on stdin, never on a command line
#                            that eww builds (SSIDs and passwords are untrusted)
#   network.sh rescan        scan now; net_scanning is true until the scan is
#                            done, and the fresh list is pushed straight away
#   network.sh disconnect | toggle-wifi
#
# Panel state lives in eww vars: net_scanning, net_busy (SSID being joined), net_error,
# net_pw_for (SSID whose password row is open).

run=${XDG_RUNTIME_DIR:-/tmp}
cache=$run/eww-wifi.json # the list exactly as the panel shows it
pwfor=$run/eww-wifi-pw   # SSID the password row belongs to
knowncache=$run/eww-wifi-known.json

wifidev() { nmcli -t -f DEVICE,TYPE device | awk -F: '$2 == "wifi" { print $1; exit }'; }

# nmcli -t output to JSON rows: split on unescaped ":" and undo nmcli's "\:" / "\\".
rows() {
    jq -Rsc --argjson n "$1" '
      split("\n") | map(select(length > 0)
        | gsub("\\\\\\\\"; "\u0002") | gsub("\\\\:"; "\u0001") | split(":")
        | map(gsub("\u0001"; ":") | gsub("\u0002"; "\\")) | .[0:$n])'
}

status() {
    local radio devs signal
    radio=$(nmcli radio wifi)
    devs=$(nmcli -t -f TYPE,STATE,CONNECTION device | rows 3)
    signal=$(nmcli -t -f IN-USE,SIGNAL device wifi list --rescan no 2>/dev/null | awk -F: '$1 == "*" { print $2; exit }')
    jq -nc --arg radio "$radio" --argjson devs "$devs" --arg signal "${signal:-0}" '
      ($devs | map(select(.[1] == "connected" and (.[0] == "ethernet" or .[0] == "wifi")))
             | sort_by(.[0] != "ethernet") | .[0]) as $c
      | {radio: ($radio == "enabled"),
         kind: ($c[0] // "none"),
         name: ($c[2] // ""),
         signal: ($signal | tonumber)}'
}

list() {
    local saved new
    saved=$(nmcli -t -f NAME,TYPE connection show | rows 2)
    # Signal is kept as a 0-3 level (the icon), so the list only changes, and the
    # panel only redraws, when something visible changes.
    new=$(nmcli -t -f IN-USE,SIGNAL,SECURITY,SSID device wifi list --rescan no 2>/dev/null | rows 4 |
        jq -c --argjson saved "$saved" '
          ($saved | map(select(.[1] == "802-11-wireless") | .[0])) as $names
          | map(select(.[3] != "") | {ssid: .[3], signal: (.[1] | tonumber), secure: (.[2] != "" and .[2] != "--"), active: (.[0] == "*")})
          | group_by(.ssid)
          | map({ssid: .[0].ssid, level: ([map(.signal) | max / 25 | floor, 3] | min), secure: .[0].secure, active: any(.active)}
                | .saved = (.ssid as $s | $names | index($s) != null))
          | sort_by([(.active | not), (.saved | not), -.level, (.ssid | ascii_downcase)]) | .[0:20]
          | to_entries | map(.value + {i: .key})')
    [[ -n $new && $new == "$(cat "$cache" 2>/dev/null)" && -n $listed ]] && return
    listed=1
    printf '%s\n' "$new" >"$cache.tmp"
    mv -f "$cache.tmp" "$cache"
    printf '%s\n' "$new"
}

# Saved Wi-Fi profiles: the active one first, then those in range now (by
# name), then most recently used.
known() {
    local new
    new=$(jq -nc \
        --argjson profiles "$(nmcli -t -f NAME,UUID,TYPE,TIMESTAMP,ACTIVE connection show | rows 5)" \
        --argjson scan "$(nmcli -t -f SSID device wifi list --rescan no 2>/dev/null | rows 1)" '
          ($scan | map(.[0])) as $near
          | $profiles | map(select(.[2] == "802-11-wireless")
              | {name: .[0], uuid: .[1], used: (.[3] | tonumber? // 0), active: (.[4] == "yes")}
              | .near = (.name as $n | $near | index($n) != null))
          | sort_by([(.active | not), (.near | not), -.used])
          | to_entries | map(.value + {i: .key} | del(.used))')
    [[ -n $new && $new == "$(cat "$knowncache" 2>/dev/null)" && -n $knownlisted ]] && return
    knownlisted=1
    printf '%s\n' "$new" >"$knowncache.tmp"
    mv -f "$knowncache.tmp" "$knowncache"
    printf '%s\n' "$new"
}

# Re-run $1 now, on every NetworkManager change, and every $2 seconds.
watch() {
    "$1"
    {
        nmcli monitor &
        while sleep "$2"; do echo tick; done
    } | while read -r _; do
        while read -r -t 0.3 _; do :; done
        "$1"
    done
}

set_state() { eww update "$@" >/dev/null 2>&1; }

# Open the panel's password row for $1 (clearing it first gives a fresh, empty
# field), with an optional message $2.
ask_password() {
    printf '%s' "$1" >"$pwfor"
    set_state net_pw_for=
    set_state net_pw_for="$1" net_error="$2"
}

# Join $ssid; with a password on stdin when $2 = pw.
join() {
    local ssid=$1 out rc
    set_state net_busy="$ssid" net_error= net_pw_for=
    if [[ $2 == pw ]]; then
        local pw esc
        IFS= read -r pw
        # A new password replaces any old profile for this network, and a wrong
        # one must not leave a broken profile behind.
        esc=${ssid//\\/\\\\}
        esc=${esc//:/\\:}
        forget() { nmcli -t -f NAME,UUID connection show | awk -v s="$esc:" 'index($0, s) == 1 { print substr($0, length(s) + 1) }' | xargs -r nmcli connection delete >/dev/null; }
        forget
        out=$(nmcli device wifi connect "$ssid" password "$pw" 2>&1)
        rc=$?
        ((rc == 0)) || forget
    else
        out=$(nmcli device wifi connect "$ssid" 2>&1)
        rc=$?
    fi
    set_state net_busy=
    if ((rc != 0)); then
        if [[ $out == *ecrets* || $out == *assword* || $out == *"property is missing"* ]]; then
            ask_password "$ssid" "${2:+Wrong password}"
        else
            set_state net_error="$(sed -E 's/^Error: //; s/\.$//' <<<"$out" | head -1)"
        fi
    fi
}

# The panel's actions come from clicks, and eww kills a click's command after
# 200ms (the widget's :timeout): nmcli takes seconds, so net_busy / net_scanning
# were never cleared. Re-run those detached (stdin, connect-pw's password, goes
# along). Not the listeners: eww reads their output.
case $1 in
    connect | up | connect-pw | disconnect | toggle-wifi | rescan)
        [[ -n $EWW_DETACHED ]] || EWW_DETACHED=1 exec setsid -f "$0" "$@"
        ;;
esac

case $1 in
    status) watch status 15 ;;
    list)
        "$0" rescan &
        watch list 4
        ;;
    connect)
        [[ $2 =~ ^[0-9]+$ ]] || exit 1
        net=$(jq -c --argjson i "$2" '.[$i] // empty' "$cache") || exit 1
        [[ -n $net ]] || exit 1
        ssid=$(jq -r .ssid <<<"$net")
        if [[ $(jq -r .active <<<"$net") == true ]]; then
            exit 0
        elif [[ $(jq -r '.secure and (.saved | not)' <<<"$net") == true ]]; then
            ask_password "$ssid"
        else
            join "$ssid"
        fi
        ;;
    known) watch known 10 ;;
    up)
        # Force a saved profile up, even one the scan doesn't show (hidden
        # networks, or to pick it over another saved one in range).
        [[ $2 =~ ^[0-9]+$ ]] || exit 1
        net=$(jq -c --argjson i "$2" '.[$i] // empty' "$knowncache") || exit 1
        [[ -n $net ]] || exit 1
        name=$(jq -r .name <<<"$net")
        set_state net_busy="$name" net_error= net_pw_for=
        out=$(nmcli connection up uuid "$(jq -r .uuid <<<"$net")" 2>&1)
        rc=$?
        set_state net_busy=
        ((rc == 0)) || set_state net_error="$(sed -E 's/^Error: //; s/\.$//' <<<"$out" | head -1)"
        ;;
    connect-pw)
        [[ -s $pwfor ]] || exit 1
        join "$(<"$pwfor")" pw
        ;;
    disconnect) nmcli device disconnect "$(wifidev)" >/dev/null 2>&1 ;;
    toggle-wifi)
        if [[ $(nmcli radio wifi) == enabled ]]; then nmcli radio wifi off; else nmcli radio wifi on; fi
        ;;
    rescan)
        [[ $(eww get net_scanning 2>/dev/null) == true ]] && exit 0
        set_state net_scanning=true
        # --rescan yes waits for the scan to finish (a few seconds)
        nmcli -f SSID device wifi list --rescan yes >/dev/null 2>&1
        eww update wifi="$(list)" known="$(known)" >/dev/null 2>&1
        set_state net_scanning=false
        ;;
    *)
        echo "usage: $0 status|list|known|connect N|up N|connect-pw|disconnect|toggle-wifi|rescan" >&2
        exit 1
        ;;
esac
