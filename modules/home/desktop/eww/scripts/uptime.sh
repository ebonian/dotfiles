#!/bin/sh
# Uptime as "3d 2h 30m" for the session panel. Read from /proc: the `uptime`
# first on PATH may be coreutils', which has no -p.
awk '{ s = int($1); d = int(s / 86400); h = int(s % 86400 / 3600); m = int(s % 3600 / 60)
       if (d) printf "%dd ", d; if (d || h) printf "%dh ", h; printf "%dm\n", m }' /proc/uptime
