#!/bin/sh
# Builds the native add-on, imports the project, type-checks every script and runs the unit tests.
# Runs inside the avatar-dev container: dev/run.sh dev/check.sh
set -eu
dev/import.sh

status=0
find . -name '*.gd' -not -path './.godot/*' -not -path './build/*' -not -path './tests/backdrop/*' -print0 |
	xargs -0 -n 1 -P 4 dev/type_check.sh && echo "scripts: all type-checked" || status=1
# A suite that does not compile would leave the runner waiting forever.
test_log=$(timeout 120 godot --headless --script res://tests/run.gd 2>&1) || status=1
echo "$test_log"
# A script error ends a test early, and what it checked before that passed.
if echo "$test_log" | grep -q 'SCRIPT ERROR'; then status=1; fi
exit "$status"
