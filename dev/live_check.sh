#!/bin/sh
# Watches a running avatar on a headless desktop.
# Usage: dev/run.sh dev/live_check.sh movement|reactions|command|menu|hyprland|media|voice
#   movement   it moves, and looks at a cursor outside its window
#   reactions  clicks, strokes, falling asleep and waking
#   command    the avatar command: bubbles, questions, hiding
#   menu       dragging, resizing, hiding and quitting
#   hyprland   fullscreen apps and remembering its place, with a stand-in
#   media      music and video, with stand-ins for Hyprland and PipeWire
#   voice      reading aloud, with a stand-in for PipeWire; needs voice/fetch.sh and voice/speaker/build.sh
set -eu
output=/work/build/$1
mkdir -p "$output"
. dev/headless_desktop.sh
place_avatar_on_desktop
build_pointer
[ -x client/bin/linux/avatar ] || AVATAR_PLATFORMS=linux client/build.sh
start_desktop "$output/sway.log"
python3 "dev/$1_check.py" "$output"
