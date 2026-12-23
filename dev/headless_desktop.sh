# A Wayland desktop without a display, for the scripts that need a real window.
# Source this, write /tmp/sway.conf, then call start_desktop LOG_FILE.
export XDG_RUNTIME_DIR=/tmp/runtime HOME=/tmp/home
mkdir -p -m 700 "$XDG_RUNTIME_DIR" "$HOME"
# Without an import Godot knows none of the scripts.
[ -f /work/.godot/global_script_class_cache.cfg ] || /work/dev/import.sh
export WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1

wait_for() {
	description=$1; shift
	for _ in $(seq 200); do
		"$@" >/dev/null 2>&1 && return
		sleep 0.2
	done
	echo "FAIL  timed out waiting for $description"
	exit 1
}

start_desktop() {
	sway -c /tmp/sway.conf >"$1" 2>&1 &
	wait_for "the desktop" sh -c 'ls "$XDG_RUNTIME_DIR"/wayland-? "$XDG_RUNTIME_DIR"/sway-ipc.*'
	WAYLAND_DISPLAY=$(basename "$(ls "$XDG_RUNTIME_DIR"/wayland-? | head -1)")
	SWAYSOCK=$(ls "$XDG_RUNTIME_DIR"/sway-ipc.*)
	export WAYLAND_DISPLAY SWAYSOCK
}

# A window of 500x720 at 100,0, over nothing.
place_avatar_on_desktop() {
	cat > /tmp/sway.conf <<-CONFIG
	output HEADLESS-1 resolution 1200x900
	default_border none
	for_window [app_id="^Avatar$"] floating enable, move position 100 0
	CONFIG
}

# /tmp/vpointer moves and clicks the desktop's pointer.
build_pointer() {
	protocol=/work/dev/wlr-virtual-pointer-unstable-v1.xml
	wayland-scanner client-header "$protocol" /tmp/wlr-virtual-pointer-unstable-v1-client-protocol.h
	wayland-scanner private-code "$protocol" /tmp/virtual-pointer.c
	clang -I/tmp -o /tmp/vpointer /work/dev/vpointer.c /tmp/virtual-pointer.c -lwayland-client
}
