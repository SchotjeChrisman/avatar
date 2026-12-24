#!/bin/sh
# Photographs every mood and films every gesture into contact sheets, to judge
# the movement without a display. The sheets land in build/film/.
# Usage: dev/run.sh dev/film.sh [moods|sleep|prance|music|pokes|SPOT|GESTURE]...
set -eu
. dev/headless_desktop.sh
mkdir -p build/film
[ $# -gt 0 ] || rm -f build/film/*.png
place_avatar_on_desktop
start_desktop build/film/sway.log
VK_DRIVER_FILES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json) \
	godot --path /work --rendering-method mobile res://dev/film.tscn -- "$@"
