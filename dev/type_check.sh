#!/bin/sh
# Type-checks one script: dev/type_check.sh ./main.gd
log=$(timeout 60 godot --headless --check-only --script "res://${1#./}" 2>&1) || { echo "$log"; exit 1; }
if echo "$log" | grep -A1 -E 'SCRIPT ERROR|Parse Error'; then exit 1; fi
