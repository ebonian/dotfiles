#!/usr/bin/env bash
# hyprlock's blinking cursor (the "cursor" label in hyprlock.conf, re-run every
# 500 ms): the bar on one run, nothing on the next. A file remembers which, so
# it alternates steadily however the runs drift.
f=${XDG_RUNTIME_DIR:-/tmp}/hyprlock-blink
if [[ -e $f ]]; then
    rm -f "$f"
    echo " "
else
    : >"$f"
    echo "▌"
fi
