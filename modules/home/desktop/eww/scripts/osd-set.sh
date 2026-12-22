#!/usr/bin/env bash
# Indicator bar drag: osd-set.sh volume|mic|brightness PERCENT
kind=$1 level=$2
[[ $kind =~ ^(volume|mic|brightness)$ && $level =~ ^[0-9]+$ ]] || exit 1
((level > 100)) && level=100

case $kind in
    volume | mic)
        [[ $kind == volume ]] && dev=@DEFAULT_AUDIO_SINK@ || dev=@DEFAULT_AUDIO_SOURCE@
        wpctl set-mute "$dev" 0
        wpctl set-volume "$dev" "${level}%"
        ;;
    brightness)
        ((level < 1)) && level=1 # never fully dark
        brightnessctl -q -d 'amdgpu_bl*' set "${level}%"
        ;;
esac
eww update osd="{\"kind\":\"$kind\",\"level\":$level,\"muted\":false}"
