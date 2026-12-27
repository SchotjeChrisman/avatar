#!/bin/sh
# Builds the Linux program and the Mac app into build/.
# Runs inside the avatar-dev container: dev/run.sh dev/export.sh
set -eu
[ -d voice/bin/chatterbox ] || { echo "run voice/fetch.sh first, outside the container"; exit 1; }
dev/import.sh
client/build.sh
voice/speaker/build.sh
for preset in Linux macOS; do
	folder=build/$(echo "$preset" | tr '[:upper:]' '[:lower:]')
	rm -rf "$folder"
	mkdir -p "$folder"
	log=$(godot --headless --export-release "$preset" 2>&1) || { echo "$log"; exit 1; }
	if echo "$log" | grep -E 'ERROR'; then exit 1; fi
	platform=$(basename "$folder")
	cp "client/bin/$platform/avatar" "$folder/avatar"
	mkdir "$folder/voice"
	cp -r "voice/bin/$platform" voice/bin/chatterbox voice/tiger voice/licenses "$folder/voice/"
	if [ "$preset" = macOS ]; then
		python3 dev/add_to_zip.py "$folder/Avatar.zip" "$folder/avatar" "$folder/voice"
		rm -r "$folder/avatar" "$folder/voice"
	fi
	ls -lh "$folder"
done
