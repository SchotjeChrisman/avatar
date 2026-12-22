#!/bin/sh
# Builds the native add-on and imports the project. Fails on any warning.
set -eu
native/build.sh
# Godot crashes at the end of the import that first discovers an add-on
# (godotengine/godot#111645), so it is listed beforehand.
mkdir -p .godot build
touch build/.gdignore
echo "res://native/desktop_window.gdextension" > .godot/extension_list.cfg
import_log=$(godot --headless --import 2>&1) || { echo "$import_log"; exit 1; }
if echo "$import_log" | grep -E 'ERROR|WARNING' | grep -v 'another project.godot at res://tests/backdrop'; then exit 1; fi
