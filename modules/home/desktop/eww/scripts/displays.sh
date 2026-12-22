#!/usr/bin/env bash
# Display layouts for the display menu (scripts/menu.sh, SUPER+SHIFT+P).
#   displays.sh probe              current layout as JSON {mode, side, ext, label}
#   displays.sh apply MODE [SIDE]  laptop|mirror|extend|external [left|above|right|below]
# apply writes ~/.local/state/hypr/displays.lua (delete it to go back to
# monitors.lua). Only the first external display is handled.

state_dir=${XDG_STATE_HOME:-$HOME/.local/state}/hypr
nwg=${XDG_CONFIG_HOME:-$HOME/.config}/hypr/monitors.lua

# built-in panel ($i) and first external ($e)
PICK='
  def internal: .name | test("^(eDP|LVDS|DSI)");
  ([.[] | select(internal)][0]) as $i
  | ([.[] | select(internal | not)][0]) as $e'

probe() {
    hyprctl -j monitors all | jq -c "$PICK"'
      | def box: {x, y, w: (.width / .scale), h: (.height / .scale)};
        if $e == null then {mode: "laptop", side: "right", ext: "", label: ""}
        else
          ($e.description | gsub("^\\s+|\\s+$"; "")) as $d
          | {ext: $e.name, label: (if $d == "" then $e.name else $d end)}
          + (if $i == null or $i.disabled then {mode: "external", side: "right"}
             elif $e.disabled then {mode: "laptop", side: "right"}
             elif $e.mirrorOf != "none" or $i.mirrorOf != "none" then {mode: "mirror", side: "right"}
             else
               ($i | box) as $a | ($e | box) as $b
               | {mode: "extend",
                  side: (if $b.x >= $a.x + $a.w - 1 then "right"
                         elif $b.x + $b.w <= $a.x + 1 then "left"
                         elif $b.y + $b.h <= $a.y + 1 then "above"
                         else "below" end)}
             end)
        end'
}

apply() {
    local mode=$1 side=${2:-right} mons ext line nmode nscale rules
    [[ $mode =~ ^(laptop|mirror|extend|external)$ ]] || exit 1
    [[ $side =~ ^(left|above|right|below)$ ]] || exit 1
    mons=$(hyprctl -j monitors all)

    # the external's mode/scale from monitors.lua (nwg-displays), if any
    ext=$(jq -r "$PICK"' | $e.name // ""' <<<"$mons")
    if [[ -n $ext && -f $nwg ]]; then
        line=$(grep -E "output *= *\"$ext\"" "$nwg" | head -n1)
        nmode=$(sed -nE 's/.*mode *= *"([0-9]+x[0-9]+[^"]*)".*/\1/p' <<<"$line")
        nscale=$(sed -nE 's/.*scale *= *([0-9.]+).*/\1/p' <<<"$line")
    fi

    rules=$(jq -r --arg mode "$mode" --arg side "$side" \
        --arg nmode "${nmode:-}" --arg nscale "${nscale:-}" "$PICK"'
      # a screen keeps its own mode while showing its own picture, else
      # (external) the monitors.lua one, else its preferred
      | def own: {mode: "\(.width)x\(.height)@\(.refreshRate)", w: .width, h: .height,
                  s: (if .scale > 0 then .scale else 1 end)};
        def first: (.availableModes[0] | sub("Hz$"; "")) as $m
                   | ($m | capture("^(?<w>[0-9]+)x(?<h>[0-9]+)")) as $wh
                   | {mode: $m, w: ($wh.w | tonumber), h: ($wh.h | tonumber),
                      s: (if .scale > 0 then .scale else 1 end)};
        def nwg: ($nmode | capture("^(?<w>[0-9]+)x(?<h>[0-9]+)")) as $wh
                 | {mode: $nmode, w: ($wh.w | tonumber), h: ($wh.h | tonumber),
                    s: (if $nscale == "" then 1 else ($nscale | tonumber) end)};
        def settings: if (.disabled | not) and .mirrorOf == "none" and .width > 0 then own else first end;

        if $i == null or ($e == null and $mode != "laptop") then error("no such displays") else . end
        | ($i | settings) as $is
        | (if $e == null then null
           elif ($e.disabled | not) and $e.mirrorOf == "none" and $e.width > 0 then ($e | own)
           elif $nmode != "" then nwg
           else ($e | first) end) as $es
        | def on($s; $pos; $mirror): {output: .name, mode: $s.mode, scale: $s.s,
                                         position: $pos, disabled: false, mirror: $mirror};
          def off: {output: .name, disabled: true, mirror: ""};

        if $mode == "laptop" then
          [($i | on($is; "0x0"; "")), ($e | if . == null then empty else off end)]
        elif $mode == "external" then
          # external first, so there is never no screen at all
          [($e | on($es; "0x0"; "")), ($i | off)]
        elif $mode == "mirror" then
          [($i | on($is; "0x0"; "")), ($e | on($es; "auto"; $i.name))]
        else
          # centre along the shared edge, in logical px
          (($is.w / $is.s) | floor) as $iw | (($is.h / $is.s) | floor) as $ih
          | (($es.w / $es.s) | floor) as $ew | (($es.h / $es.s) | floor) as $eh
          | (if $side == "left" or $side == "right" then
               (if $eh > $ih then {iy: ((($eh - $ih) / 2) | floor), ey: 0}
                else {iy: 0, ey: ((($ih - $eh) / 2) | floor)} end)
               + (if $side == "right" then {ix: 0, ex: $iw} else {ix: $ew, ex: 0} end)
             else
               (if $ew > $iw then {ix: ((($ew - $iw) / 2) | floor), ex: 0}
                else {ix: 0, ex: ((($iw - $ew) / 2) | floor)} end)
               + (if $side == "below" then {iy: 0, ey: $ih} else {iy: $eh, ey: 0} end)
             end) as $p
          | [($i | on($is; "\($p.ix)x\($p.iy)"; "")),
             ($e | on($es; "\($p.ex)x\($p.ey)"; ""))]
        end
        | .[] | "    { " + ([to_entries[] | "\(.key) = \(.value | tojson)"] | join(", ")) + " },"
      ' <<<"$mons") || exit 1

    mkdir -p "$state_dir"
    {
        echo "-- Written by eww scripts/displays.sh (the display menu, SUPER+SHIFT+P),"
        echo "-- read by hyprland/configs/displays.lua. Delete it to go back to monitors.lua."
        echo "return {"
        echo "  mode = \"$mode\", side = \"$side\","
        echo "  rules = {"
        echo "$rules"
        echo "  },"
        echo "}"
    } >"$state_dir/displays.lua.new" && mv "$state_dir/displays.lua.new" "$state_dir/displays.lua"

    hyprctl eval 'DISPLAYS.apply()' >/dev/null
    # eww's monitor "0" may have changed or gone: re-create its windows
    sleep 1.5
    eww reload >/dev/null 2>&1
    sleep 0.5
    "$HOME/.config/hypr/scripts/bar.sh" refresh
}

case $1 in
    probe) probe ;;
    apply) apply "$2" "$3" ;;
    *)
        echo "usage: $0 probe | apply laptop|mirror|extend|external [left|above|right|below]" >&2
        exit 1
        ;;
esac
