#!/bin/sh
# Makes the zip to install from what dev/export.sh built: moves the avatar
# command and the voice into the app and signs the app again. Runs on a Mac.
# Usage: dev/package_mac.sh ZIP_TO_MAKE
set -eu
cd "$(dirname "$0")/.."
folder=build/mac-package
app=$folder/Avatar.app
rm -rf "$folder"
mkdir -p "$folder"
ditto -x -k build/macos/Avatar.zip "$folder"
# Not in Contents/MacOS: to a Mac, avatar and the app's own Avatar are the same name.
mkdir "$app/Contents/Helpers"
mv "$folder/avatar" "$app/Contents/Helpers/avatar"
mv "$folder/voice" "$app/Contents/Resources/voice"

# From the inside out: the app's signature covers those of its parts.
codesign --force --sign - "$app/Contents/Helpers/avatar" \
	"$app/Contents/Resources/voice/macos/libonnxruntime.dylib" "$app/Contents/Resources/voice/macos/sherpa-onnx-offline-tts"
codesign --force --sign - --preserve-metadata=entitlements,flags "$app"
codesign --verify --deep --strict --verbose=2 "$app"

ditto -c -k --keepParent "$app" "$1"
