#!/usr/bin/env bash
# Runs every automated test without graphics. Fails if any test fails.
# Usage: tools/run_tests.sh [extra GUT options, such as -gselect=test_timeline]
# Set GODOT if the Godot 4.8 program is not called "godot".
set -euo pipefail
cd "$(dirname "$0")/.."
godot="${GODOT:-godot}"
"$godot" --headless --import >/dev/null 2>&1 || true
log="$(mktemp)"
trap 'rm -f "$log"' EXIT
status=0
"$godot" --headless -s addons/gut/gut_cmdln.gd -gexit "$@" 2>&1 | tee "$log" || status=$?
# A test file that cannot be parsed is skipped by GUT, so treat it as a failure.
if grep -qE "SCRIPT ERROR: (Parse|Compile) Error|Failed to load script" "$log"; then
	echo "A script failed to load." >&2
	exit 1
fi
exit "$status"
