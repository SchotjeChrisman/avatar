#!/bin/sh
# Builds the program that speaks for Linux and for Macs with Apple silicon, or
# only for the platforms named in AVATAR_PLATFORMS, into voice/bin/. Needs voice/fetch.sh first.
# Runs inside the avatar-dev container: dev/run.sh voice/speaker/build.sh
set -eu
cd "$(dirname "$0")"
bin=../bin
flags="-isystem $bin/include -O2 -Wall -Wextra -Werror"
for platform in ${AVATAR_PLATFORMS:-linux macos}; do
	case $platform in
	linux)
		${CC:-clang} $flags -o $bin/linux/speak speak.c $bin/linux/libonnxruntime.so.1 -lm -Wl,-rpath,'$ORIGIN'
		;;
	macos)
		# apple/ names the few system functions used, in place of Apple's SDK.
		clang $flags --target=arm64-apple-macos14 -ffreestanding -isystem apple -fuse-ld=lld -nostdlib \
			-o $bin/macos/speak speak.c $bin/macos/libonnxruntime.1.dylib -Lapple -lSystem -Wl,-rpath,@executable_path
		;;
	esac
done
