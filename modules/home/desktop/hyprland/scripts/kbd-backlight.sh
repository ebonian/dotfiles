#!/usr/bin/env bash

# Keyboard backlight (FN+F2/F3): 4 levels, brightnessctl clamps at both ends
dev='asus::kbd_backlight'

case "$1" in
	"--inc") brightnessctl -q -d "$dev" set 1+ ;;
	"--dec") brightnessctl -q -d "$dev" set 1- ;;
	"--get") brightnessctl -d "$dev" -m | cut -d, -f3 ;;
	*) echo "usage: $0 --inc|--dec|--get" >&2; exit 1 ;;
esac
