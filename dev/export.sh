#!/bin/sh
# Builds the Linux program and the Mac app into build/.
# Runs inside the avatar-dev container: dev/run.sh dev/export.sh
set -eu
dev/import.sh
client/build.sh
for preset in Linux macOS; do
	folder=build/$(echo "$preset" | tr '[:upper:]' '[:lower:]')
	rm -rf "$folder"
	mkdir -p "$folder"
	log=$(godot --headless --export-release "$preset" 2>&1) || { echo "$log"; exit 1; }
	if echo "$log" | grep -E 'ERROR'; then exit 1; fi
	cp "client/bin/$(basename "$folder")/avatar" "$folder/avatar"
	if [ "$preset" = macOS ]; then
		python3 dev/add_to_zip.py "$folder/Avatar.zip" "$folder/avatar"
		rm "$folder/avatar"
	fi
	ls -lh "$folder"
done
