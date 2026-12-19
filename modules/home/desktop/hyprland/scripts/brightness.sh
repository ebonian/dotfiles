#!/usr/bin/env bash

# The internal panel (eDP-1) is driven by the AMD iGPU. Once the NVIDIA driver
# loads it also registers a phantom `nvidia_0` backlight that controls nothing,
# and brightnessctl's default device picks it first — so pin the AMD one.
dev='amdgpu_bl*'

# Get brightness
get_backlight() {
	brightnessctl -d "$dev" -m | cut -d, -f4
}

# Change brightness
change_backlight() {
	current_brightness=$(get_backlight | tr -d '%')
	if [[ "$1" == "5%-" ]]; then
		new_brightness=$((current_brightness - 5))
		if [[ $new_brightness -lt 1 ]]; then
			new_brightness=1
		fi
		brightnessctl -d "$dev" set "${new_brightness}%"
	else
		brightnessctl -d "$dev" set "$1"
	fi
}

# Execute accordingly
case "$1" in
	"--get")
		get_backlight
		;;
	"--inc")
		change_backlight "+5%"
		;;
	"--dec")
		change_backlight "5%-"
		;;
	*)
		get_backlight
		;;
esac
