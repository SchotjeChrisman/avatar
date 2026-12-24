#!/bin/sh
# Builds the add-on for Linux and for Macs with Apple silicon, or only for the
# platforms named in AVATAR_PLATFORMS.
# Runs inside the avatar-dev container: dev/run.sh native/build.sh
set -eu
cd "$(dirname "$0")"
mkdir -p bin
headers=$(mktemp -d)
(cd "$headers" && godot --headless --dump-gdextension-interface >/dev/null 2>&1)
flags="-I$headers -O2 -fno-math-errno -Wall -Werror -fPIC -fvisibility=hidden -shared"

for platform in ${AVATAR_PLATFORMS:-linux macos}; do
	case $platform in
	linux)
		wayland-scanner client-header ext-idle-notify-v1.xml "$headers/ext-idle-notify-v1-client-protocol.h"
		wayland-scanner private-code ext-idle-notify-v1.xml "$headers/ext-idle-notify-v1.c"
		${CC:-clang} $flags -o bin/libdesktop_window.so extension.c moments.c pipewire_sound.c wayland_registry.c wayland_window.c wayland_idle.c \
			"$headers/ext-idle-notify-v1.c" -lwayland-client -pthread
		;;
	macos)
		# apple/ names the few system symbols used, in place of Apple's SDK.
		clang $flags --target=arm64-apple-macos11 -ffreestanding -fuse-ld=lld -nostdlib \
			-Lapple -lSystem -lobjc -lCoreGraphics -lCarbon -lCoreAudio -lCoreFoundation -lIOKit -Wl,-install_name,@rpath/libdesktop_window.dylib \
			-o bin/libdesktop_window.dylib extension.c moments.c macos_window.c macos_sound.c macos_players.c
		;;
	esac
done
