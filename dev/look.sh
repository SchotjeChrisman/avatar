#!/bin/sh
# Photographs the tiger with its full look (Forward+). Lands in build/look/.
# Usage: dev/run.sh dev/look.sh [front|three-quarter|side|close|face|paws]...
set -eu
. dev/headless_desktop.sh
place_avatar_on_desktop
start_desktop /tmp/sway.log
godot --path /work --resolution 800x1000 res://dev/look.tscn -- "$@"
