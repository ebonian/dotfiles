#!/usr/bin/env bash
# Tailscale glue for the islands and the VPN panel.
#   vpn.sh status      live JSON (deflisten)
#   vpn.sh toggle      tailscale up / down
#   vpn.sh switch N    switch to account N of the last status
#   vpn.sh exit N      route through exit node N of the last status
#   vpn.sh exit-off    stop using an exit node
# Clicks send list positions, never names (names come from the tailnet).
# Changes need the user to be Tailscale's operator (modules/nixos/core/tailscale.nix).

cache=${XDG_RUNTIME_DIR:-/tmp}/eww-vpn.json # the last status, for the clicks

# `tailscale switch --list` as JSON; names can hold spaces, so cut at the header's column offsets
accounts() {
    tailscale switch --list 2>/dev/null | awk '
      NR == 1 { t = index($0, "Tailnet"); a = index($0, "Account"); next }
      t && a {
        id = substr($0, 1, t - 1); tn = substr($0, t, a - t); acc = substr($0, a)
        gsub(/^ +| +$/, "", id); gsub(/^ +| +$/, "", tn); gsub(/^ +| +$/, "", acc)
        cur = sub(/\*$/, "", acc)
        printf "%s\t%s\t%s\t%d\n", id, tn, acc, cur
      }' | jq -Rsc 'split("\n") | map(select(length > 0) | split("\t")
                     | {id: .[0], tailnet: .[1], account: .[2], current: (.[3] == "1")})'
}

status() {
    local st accts new
    st=$(tailscale status --json 2>/dev/null) || st='{}'
    accts=$(accounts)
    new=$(jq -c --argjson accts "${accts:-[]}" '
      (.Peer // {} | [.[]]) as $peers
      | {state: (.BackendState // "NoState"),
         on: (.BackendState == "Running"),
         tailnet: (.CurrentTailnet.Name // ""),
         ip: (.Self.TailscaleIPs[0] // ""),
         online: ($peers | map(select(.Online)) | length),
         devices: ($peers | length),
         exit: ($peers | map(select(.ExitNode)) | .[0].HostName // ""),
         exits: ($peers | map(select(.ExitNodeOption))
                 | sort_by([(.Online | not), (.HostName | ascii_downcase)])
                 | map({name: .HostName, ip: (.TailscaleIPs[0] // ""), online: .Online, active: .ExitNode})
                 | to_entries | map(.value + {i: .key})),
         accounts: ($accts | to_entries | map(.value + {i: .key}))}' <<<"$st")
    [[ -n $new && $new == "$(cat "$cache" 2>/dev/null)" && -n $printed ]] && return
    printed=1
    printf '%s\n' "$new" >"$cache.tmp"
    mv -f "$cache.tmp" "$cache"
    # ids stay in the cache only
    jq -c 'del(.accounts[].id, .exits[].ip)' <<<"$new"
}

# status now, on every IPN bus change, and every 30s (every 5s without the bus)
watch() {
    status
    {
        tailscale debug watch-ipn --netmap=false 2>/dev/null || while sleep 5; do echo tick; done &
        while sleep 30; do echo tick; done
    } | while read -r _; do
        while read -r -t 0.3 _; do :; done
        status
    done
}

set_state() { eww update "$@" >/dev/null 2>&1; }

# act LABEL ARGS...: vpn_busy shows LABEL meanwhile, a failure lands in vpn_error
act() {
    local what=$1 out
    shift
    set_state vpn_busy="$what" vpn_error=
    if ! out=$(timeout 20 tailscale "$@" 2>&1); then
        [[ $out == *"Access denied"* ]] && out="Not allowed: rebuild so you're the Tailscale operator"
        set_state vpn_error="$(head -1 <<<"$out")"
    fi
    set_state vpn_busy=
}

# eww kills click commands after 200ms: re-run actions detached. Not the listener.
case $1 in
    toggle | switch | exit | exit-off)
        [[ -n $EWW_DETACHED ]] || EWW_DETACHED=1 exec setsid -f "$0" "$@"
        ;;
esac

pick() { # pick LIST N FIELD: FIELD of entry N in the cached LIST
    [[ $2 =~ ^[0-9]+$ ]] || exit 1
    jq -er --arg l "$1" --argjson i "$2" --arg f "$3" '.[$l][$i][$f] // empty' "$cache" || exit 1
}

case $1 in
    status) watch ;;
    toggle)
        if [[ $(jq -r .on "$cache" 2>/dev/null) == true ]]; then
            act "Turning off…" down
        else
            act "Connecting…" up
        fi
        ;;
    switch)
        id=$(pick accounts "$2" id)
        [[ $(pick accounts "$2" current) == true ]] && exit 0
        act "Switching to $(pick accounts "$2" tailnet)…" switch "$id"
        ;;
    exit)
        ip=$(pick exits "$2" ip)
        act "Routing through $(pick exits "$2" name)…" set --exit-node="$ip"
        ;;
    exit-off) act "Leaving the exit node…" set --exit-node= ;;
    *)
        echo "usage: $0 status|toggle|switch N|exit N|exit-off" >&2
        exit 1
        ;;
esac
