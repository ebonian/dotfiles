#!/usr/bin/env bash
# Live audio state for the eww islands and the sound panel: one JSON line now and
# one after every PulseAudio/PipeWire change (pactl subscribe), e.g.
#   {"out":{id,label,desc,level,muted,default}, "in":{...},
#    "outs":[...], "ins":[...], "apps":[{id,name,media,level,muted}]}
# Ids are pactl indexes, so the widgets only ever pass integers to the shell.

emit() {
    jq -nc \
        --arg defsink "$(pactl get-default-sink 2>/dev/null)" \
        --arg defsource "$(pactl get-default-source 2>/dev/null)" \
        --argjson sinks "$(pactl -f json list sinks 2>/dev/null || echo '[]')" \
        --argjson sources "$(pactl -f json list sources 2>/dev/null || echo '[]')" \
        --argjson apps "$(pactl -f json list sink-inputs 2>/dev/null || echo '[]')" '
      # average of the channel volumes, in percent
      def pct: [.volume[]?.value_percent | rtrimstr("%") | tonumber] | if length > 0 then add / length | round else 0 end;
      # the active port ("Speaker", "Headphones") reads better than the card name
      def portname: (.active_port as $p | [.ports[]? | select(.name == $p) | .description][0]) // .description;
      def dev($def): {id: .index, label: portname, desc: .description, level: pct, muted: .mute, default: (.name == $def)};
      def none($what): {id: -1, label: "No \($what)", desc: "", level: 0, muted: true, default: true};
      ($sinks | map(dev($defsink))) as $outs
      | ($sources | map(select((.monitor_source // "") == "")) | map(dev($defsource))) as $ins
      | {
          out: ([$outs[] | select(.default)][0] // none("output")),
          in: ([$ins[] | select(.default)][0] // none("input")),
          outs: $outs,
          ins: $ins,
          apps: ($apps | map({
            id: .index,
            name: (.properties["application.name"] // .properties["application.process.binary"] // "Application"),
            media: (.properties["media.name"] // ""),
            level: pct,
            muted: .mute
          }))
        }'
}

emit
# Coalesce each burst of events (a volume drag fires dozens) into one emit.
pactl subscribe 2>/dev/null |
    grep --line-buffered -E "on (sink|source|sink-input) #|on server" |
    while read -r _; do
        while read -r -t 0.05 _; do :; done
        emit
    done
