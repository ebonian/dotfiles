#!/bin/sh
# One braille spinner frame per tenth of a second (eww defpoll "spin").
set -- ⠋ ⠙ ⠹ ⠸ ⠼ ⠴ ⠦ ⠧ ⠇ ⠏
shift "$(( $(date +%N | cut -c1) ))"
echo "$1"
