#!/usr/bin/env bash
# Runs every automated test without graphics. Fails if any test fails.
# Usage: tools/run_tests.sh [part of a test file's name]
# Set GODOT if the Godot 4.8 program is not called "godot".
set -euo pipefail
cd "$(dirname "$0")/.."
export GODOT="${GODOT:-godot}"

run_file() {
	local log status=0
	log="$(mktemp)"
	"$GODOT" --headless -s addons/gut/gut_cmdln.gd -gconfig= -gexit -glog=1 -gtest="res://$1" >"$log" 2>&1 || status=$?
	# GUT skips a file that cannot be read, so treat that as a failure.
	if grep -qE "SCRIPT ERROR|Failed to load script" "$log" || ! grep -q "All tests passed" "$log"; then
		status=1
	fi
	if [ "$status" -eq 0 ]; then
		echo "passed  $1 ($(grep -oE "Passing Tests +[0-9]+" "$log" | grep -oE "[0-9]+") tests)"
	else
		cat "$log"
		echo "FAILED  $1"
	fi
	rm -f "$log"
	return "$status"
}
export -f run_file

"$GODOT" --headless --import >/dev/null 2>&1 || true
files="$(find tests -name "test_*${1:-}*.gd" | sort)"
if [ -z "$files" ]; then
	echo "No test file matches \"${1:-}\"." >&2
	exit 1
fi
# Files do not share anything, so they run at the same time.
if echo "$files" | xargs -P "$(getconf _NPROCESSORS_ONLN)" -I{} bash -c 'run_file "$1" || exit 1' _ {}; then
	echo "All test files passed."
else
	echo "Some tests failed." >&2
	exit 1
fi
