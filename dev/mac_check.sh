#!/bin/sh
# Starts the packaged app on a Mac, talks to it with its own avatar command,
# photographs the screen, drags the tiger and changes the screen under it.
# Usage: dev/mac_check.sh ZIP PICTURE LOG
set -eu
picture=$2
log=$3
folder=$(mktemp -d)
ditto -x -k "$1" "$folder"
app=$folder/Avatar.app
desktop=$folder/mac_desktop
swiftc -o "$desktop" dev/mac_desktop.swift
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
seconds_left=30
until grep -q "made a sentence" "$log"; do
	seconds_left=$((seconds_left - 1))
	[ "$seconds_left" -gt 0 ] || { echo "FAIL  it has no voice"; cat "$log"; exit 1; }
	sleep 1
done
sleep 4
# This Mac may have nothing to play sound with, so what follows is only shown.
grep -E "made a sentence|reading aloud|read to the end|afplay" "$log"
echo "ok    it has a voice"
"$avatar" clear

set -- $("$desktop" window)
echo "the window is at $1 $2 and measures $3 by $4"
# The middle of its chest, to the left and up.
"$desktop" drag $(($1 + $3 / 2)) $(($2 + $4 * 3 / 4)) -300 -60
sleep 2
before=$1,$2
place=$("$desktop" window)
set -- $place
echo "dragged from $before to $1,$2"
[ "$1" -lt $((${before%,*} - 250)) ] || { echo "FAIL  it does not stay where it is dragged"; exit 1; }
echo "ok    it stays where it is dragged"
"$desktop" change-screen
[ "$("$desktop" window)" = "$place" ] || { echo "FAIL  now at $("$desktop" window) instead of $place"; exit 1; }
echo "ok    it is still there after the screen changed and came back"
if grep ERROR "$log"; then echo "FAIL  errors in the log"; exit 1; fi
echo "ok    no errors in the log"
