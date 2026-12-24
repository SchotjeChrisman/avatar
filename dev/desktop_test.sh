#!/bin/sh
# Starts the avatar over another app's window on a headless Wayland desktop and
# checks transparency, click-through and staying on top.
# Usage: dev/run.sh dev/desktop_test.sh [OUTPUT_SCALE] [EXPORTED_PROGRAM]
set -eu
scale=${1:-1}
avatar_command=${2:-godot --path /work}
output=/work/build/desktop-test-$scale
mkdir -p "$output"
. dev/headless_desktop.sh

build_pointer
cat > /tmp/sway.conf <<CONFIG
output HEADLESS-1 resolution $(python3 -c "print(f'{int(1200 * $scale)}x{int(900 * $scale)}')") scale $scale
default_border none
focus_on_window_activation none
for_window [app_id="^Avatar$"] floating enable, sticky enable, move position 100 0
CONFIG

window_is_open() { swaymsg -t get_tree | grep -q "\"app_id\": \"$1\""; }

start_desktop "$output/sway.log"

godot --path /work/tests/backdrop >"$output/backdrop.log" 2>&1 &
backdrop=$!
wait_for "the backdrop window" window_is_open Backdrop
# Mesa's driver shows transparent windows but crashes on Forward+.
VK_DRIVER_FILES=${MESA_DRIVER:-$(ls /usr/share/vulkan/icd.d/lvp_icd*.json)} \
	$avatar_command --verbose --rendering-method mobile -- --still --thin-fur >"$output/avatar.log" 2>&1 &
avatar=$!
wait_for "the avatar window" window_is_open Avatar
click_area_is_set() {
	startup_picture=$((${startup_picture:-0} + 1))
	grim "$output/startup-$startup_picture.png"
	grep -q "click area" "$output/avatar.log"
}
rm -f "$output"/startup-*.png
wait_for "the click area" click_area_is_set
sleep 2
python3 -I dev/desktop_check.py "$output" && status=0 || status=1
kill -0 "$avatar" && kill -0 "$backdrop" && echo "ok    both apps are still running" || status=1
exit "$status"
