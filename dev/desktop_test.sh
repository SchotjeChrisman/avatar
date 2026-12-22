#!/bin/sh
# Starts the avatar over another app's window on a headless Wayland desktop and
# checks transparency, click-through and staying on top.
# Usage: dev/run.sh dev/desktop_test.sh [OUTPUT_SCALE] [EXPORTED_PROGRAM]
set -eu
scale=${1:-1}
avatar_command=${2:-godot --path /work}
output=/work/build/desktop-test-$scale
mkdir -p "$output"
export XDG_RUNTIME_DIR=/tmp/runtime HOME=/tmp/home
mkdir -p -m 700 "$XDG_RUNTIME_DIR" "$HOME"
export WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1

protocol=/work/dev/wlr-virtual-pointer-unstable-v1.xml
wayland-scanner client-header "$protocol" /tmp/wlr-virtual-pointer-unstable-v1-client-protocol.h
wayland-scanner private-code "$protocol" /tmp/virtual-pointer.c
clang -I/tmp -o /tmp/vpointer dev/vpointer.c /tmp/virtual-pointer.c -lwayland-client

cat > /tmp/sway.conf <<CONFIG
output HEADLESS-1 resolution $(python3 -c "print(f'{int(1200 * $scale)}x{int(900 * $scale)}')") scale $scale
default_border none
focus_on_window_activation none
for_window [app_id="^Avatar$"] floating enable, sticky enable, move position 100 60
CONFIG

wait_for() {
	description=$1; shift
	for _ in $(seq 200); do
		"$@" >/dev/null 2>&1 && return
		sleep 0.2
	done
	echo "FAIL  timed out waiting for $description"
	exit 1
}
window_is_open() { swaymsg -t get_tree | grep -q "\"app_id\": \"$1\""; }

sway -c /tmp/sway.conf >"$output/sway.log" 2>&1 &
wait_for "the desktop" sh -c 'ls "$XDG_RUNTIME_DIR"/wayland-? "$XDG_RUNTIME_DIR"/sway-ipc.*'
WAYLAND_DISPLAY=$(basename "$(ls "$XDG_RUNTIME_DIR"/wayland-? | head -1)")
SWAYSOCK=$(ls "$XDG_RUNTIME_DIR"/sway-ipc.*)
export WAYLAND_DISPLAY SWAYSOCK

godot --path /work/tests/backdrop >"$output/backdrop.log" 2>&1 &
backdrop=$!
wait_for "the backdrop window" window_is_open Backdrop
# Mesa's driver shows transparent windows but crashes on Forward+.
VK_DRIVER_FILES=${MESA_DRIVER:-$(ls /usr/share/vulkan/icd.d/lvp_icd*.json)} \
	$avatar_command --verbose --rendering-method mobile >"$output/avatar.log" 2>&1 &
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
