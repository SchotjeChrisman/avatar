#!/bin/sh
# Builds the native add-on, imports the project, type-checks every script and runs the unit tests.
# Runs inside the avatar-dev container: dev/run.sh dev/check.sh
set -eu
dev/import.sh
status=0
for script in $(find . -name '*.gd' -not -path './.godot/*' -not -path './build/*' -not -path './tests/backdrop/*'); do
	log=$(godot --headless --check-only --script "res://${script#./}" 2>&1) || { echo "$log"; status=1; }
	if echo "$log" | grep -E 'SCRIPT ERROR|Parse Error'; then status=1; fi
done
[ "$status" -eq 0 ] && echo "scripts: all type-checked"
godot --headless --script res://tests/run.gd || status=1
exit "$status"
