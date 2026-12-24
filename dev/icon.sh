#!/bin/sh
# Draws the app's icon, icon.png: the tiger's face with its full look.
# Usage: dev/run.sh dev/icon.sh
set -eu
. dev/headless_desktop.sh
place_avatar_on_desktop
# A window never gets larger than its screen.
sed -i 's/resolution .*/resolution 1648x1648/' /tmp/sway.conf
start_desktop /tmp/sway.log
godot --path /work --resolution 1648x1648 res://dev/look.tscn -- face
python3 dev/icon.py build/look/face.png icon.png
