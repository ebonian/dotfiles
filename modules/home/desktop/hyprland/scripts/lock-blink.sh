#!/usr/bin/env bash
# hyprlock's blinking cursor label; a state file keeps it alternating however the runs drift
f=${XDG_RUNTIME_DIR:-/tmp}/hyprlock-blink
if [[ -e $f ]]; then
    rm -f "$f"
    echo " "
else
    : >"$f"
    echo "▌"
fi
