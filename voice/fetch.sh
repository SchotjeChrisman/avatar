#!/bin/sh
# Downloads Chatterbox, which the voice is made with, and ONNX Runtime, which
# runs it, into voice/bin/, for the platforms named in AVATAR_PLATFORMS or for
# both. Takes the files from the folder AVATAR_VOICE_FILES instead when that is set.
set -eu
cd "$(dirname "$0")"
multilingual=https://huggingface.co/onnx-community/chatterbox-multilingual-ONNX/resolve/452d3f434aa592098f1eedac9099f33642ab2da5/onnx
turbo=https://huggingface.co/ResembleAI/chatterbox-turbo-ONNX/resolve/d21799bd0354adb85e348b8a0442a8405110a2cf/onnx
runtime=https://github.com/microsoft/onnxruntime/releases/download/v1.32.0

is_whole() {
	[ -f "$1" ] && echo "$2  $1" | sha256sum -c --status
}

# Usage: fetch URL SHA256 FOLDER
fetch() {
	file=$3/$(basename "$1")
	is_whole "$file" "$2" && return
	mkdir -p "$3"
	if [ -n "${AVATAR_VOICE_FILES:-}" ]; then
		cp "$AVATAR_VOICE_FILES/$(basename "$1")" "$file"
	else
		curl -fsSL --retry 3 -o "$file" "$1"
	fi
	is_whole "$file" "$2" || { echo "$1 is not the file it should be"; exit 1; }
}

# Usage: unpack ARCHIVE LIBRARY FOLDER NAME, where NAME is what programs look for.
unpack() {
	mkdir -p "$3" bin/include
	tar -xzf "$1" -C bin/include --strip-components=2 "$(basename "$1" .tgz)/include"
	tar -xzOf "$1" "$(basename "$1" .tgz)/lib/$2" >"$3/$4"
	chmod 755 "$3/$4"
}

mkdir -p bin
# Nothing in there is for Godot to import.
touch bin/.gdignore
fetch $multilingual/embed_tokens.onnx f785819ca4f6271262d5bb8971d62796c3a909e3b031982c113dbe83a4c3b854 bin/chatterbox
fetch $multilingual/embed_tokens.onnx_data 2a15f7dd73b2ee47f6edf87740324011594b5a528ed6471ae55e327ed6cad68c bin/chatterbox
fetch $multilingual/language_model_q4.onnx 7f8cdca83b2493536cbf3acf421199808a3d68736f55f4eabd20ef8a99da4313 bin/chatterbox
fetch $multilingual/language_model_q4.onnx_data e79ab8784122a501718868b9631ff46e151c552d9b24e50f25d721f375e3526c bin/chatterbox
# The one of Turbo needs one round where the multilingual one needs ten, and knows the same sounds.
fetch $turbo/conditional_decoder_q4.onnx dccb7a6cea3472dc7f7d070eeb70ade18e6327fb4ec61a3d62cf211bfed90ea2 bin/chatterbox
fetch $turbo/conditional_decoder_q4.onnx_data b5c5317e0b79a1a19dd3d5e2b2091ea06b15716716ab801a54eaeb906c6971ec bin/chatterbox
for platform in ${AVATAR_PLATFORMS:-linux macos}; do
	case $platform in
	linux)
		archive=onnxruntime-linux-x64-1.32.0.tgz
		fetch $runtime/$archive bb169b7e374731730d2ae406fb39de7be4b315f413a9132efe896261c31bb503 bin/archives
		unpack bin/archives/$archive libonnxruntime.so.1.32.0 bin/linux libonnxruntime.so.1
		;;
	macos)
		archive=onnxruntime-osx-arm64-1.32.0.tgz
		fetch $runtime/$archive 8ddca23f532b9d4fbb279ba9b08dab6c0ac94fdc9aec2eb44a1db7049216c043 bin/archives
		unpack bin/archives/$archive libonnxruntime.1.32.0.dylib bin/macos libonnxruntime.1.dylib
		;;
	esac
done
