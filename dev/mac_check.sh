#!/bin/sh
# Starts the packaged app on a Mac, talks to it with its own avatar command and
# photographs the screen. Usage: dev/mac_check.sh ZIP PICTURE LOG
set -eu
picture=$2
log=$3
folder=$(mktemp -d)
ditto -x -k "$1" "$folder"
app=$folder/Avatar.app
avatar=$app/Contents/Helpers/avatar

"$app/Contents/MacOS/Avatar" --verbose -- --thin-fur >"$log" 2>&1 &
process=$!
trap 'kill "$process" 2>/dev/null || true; rm -rf "$folder"' EXIT

seconds_left=60
until grep -q "sat down in its place" "$log" && "$avatar" status; do
	kill -0 "$process" || { echo "FAIL  it stopped"; cat "$log"; exit 1; }
	seconds_left=$((seconds_left - 1))
	[ "$seconds_left" -gt 0 ] || { echo "FAIL  it does not answer"; cat "$log"; exit 1; }
	sleep 1
done
echo "ok    it runs and answers"
"$avatar" say "Hello from a real Mac" --mood happy --from Check --for 1m
sleep 3
screencapture -x "$picture"
kill -0 "$process" || { echo "FAIL  it stopped while talking"; cat "$log"; exit 1; }
echo "ok    it talks"
if grep ERROR "$log"; then echo "FAIL  errors in the log"; exit 1; fi
echo "ok    no errors in the log"
