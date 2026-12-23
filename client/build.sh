#!/bin/sh
# Builds the `avatar` command for Linux and for Macs with Apple silicon, or only
# for the platforms named in AVATAR_PLATFORMS, into client/bin/.
# Runs inside the avatar-dev container: dev/run.sh client/build.sh
set -eu
cd "$(dirname "$0")"
export CARGO_TARGET_DIR=${CARGO_TARGET_DIR:-target}
for platform in ${AVATAR_PLATFORMS:-linux macos}; do
	mkdir -p "bin/$platform"
	case $platform in
	linux)
		cargo build --quiet --release --locked --offline
		cp "$CARGO_TARGET_DIR/release/avatar" bin/linux/avatar
		;;
	macos)
		# apple/ names the system symbols used, in place of Apple's SDK.
		CARGO_TARGET_AARCH64_APPLE_DARWIN_LINKER=clang \
		CARGO_TARGET_AARCH64_APPLE_DARWIN_RUSTFLAGS="-Clink-arg=--target=arm64-apple-macos11 -Clink-arg=-fuse-ld=lld -Clink-arg=-L$PWD/apple -Clink-arg=-nostdlib -Clink-arg=-lSystem" \
			cargo build --quiet --release --locked --offline --target aarch64-apple-darwin
		cp "$CARGO_TARGET_DIR/aarch64-apple-darwin/release/avatar" bin/macos/avatar
		;;
	esac
done
