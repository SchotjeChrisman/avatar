#!/bin/sh
# Downloads the voice and the program that speaks with it into voice/bin/, for
# the platforms named in AVATAR_PLATFORMS or for both. Takes the archives from
# the folder AVATAR_VOICE_ARCHIVES instead when that is set.
set -eu
cd "$(dirname "$0")"
releases=https://github.com/k2-fsa/sherpa-onnx/releases/download

# Usage: fetch URL SHA256 FOLDER FILES...
fetch() {
	url=$1 checksum=$2 folder=$3
	shift 3
	[ -e "$folder/$checksum" ] && return
	unpacked=$(mktemp -d)
	if [ -n "${AVATAR_VOICE_ARCHIVES:-}" ]; then
		cp "$AVATAR_VOICE_ARCHIVES/$(basename "$url")" "$unpacked/archive"
	else
		curl -fsSL -o "$unpacked/archive" "$url"
	fi
	echo "$checksum  $unpacked/archive" | sha256sum -c --quiet
	tar -xjf "$unpacked/archive" -C "$unpacked" --strip-components=1
	rm -rf "$folder"
	mkdir -p "$folder"
	for file; do mv "$unpacked/$file" "$folder/"; done
	rm -r "$unpacked"
	touch "$folder/$checksum"
}

mkdir -p bin
# Nothing in there is for Godot to import.
touch bin/.gdignore
fetch "$releases/tts-models/sherpa-onnx-supertonic-3-tts-int8-2026-05-11.tar.bz2" \
	82fa96f91c4ef8abaae3a14a3f4153facf88bed821d1f7331cec2700f432c427 bin/model \
	duration_predictor.int8.onnx text_encoder.int8.onnx vector_estimator.int8.onnx vocoder.int8.onnx \
	tts.json unicode_indexer.bin voice.bin
for platform in ${AVATAR_PLATFORMS:-linux macos}; do
	case $platform in
	linux)
		fetch "$releases/v2.0.4/sherpa-onnx-v2.0.4-linux-x64-shared.tar.bz2" \
			941e4d2617bd6cc7a57c0b5db13d1066cecaf1972c500e885bbfd754d441f4d0 bin/linux \
			bin/sherpa-onnx-offline-tts lib/libonnxruntime.so
		;;
	macos)
		fetch "$releases/v2.0.4/sherpa-onnx-v2.0.4-osx-arm64-shared.tar.bz2" \
			c90764fa60b1a9df34e67e2770a41d1f55e7e412c0f8a38cf43415b5ab8e028e bin/macos \
			bin/sherpa-onnx-offline-tts lib/libonnxruntime.dylib
		;;
	esac
done
