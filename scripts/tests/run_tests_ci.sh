#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
GODOT="${GODOT:-godot}"
if [ -x /tmp/godot/Godot_v4.7-stable_linux.x86_64 ]; then
	GODOT=/tmp/godot/Godot_v4.7-stable_linux.x86_64
fi
mkdir -p build
LOG=build/run_tests.log
set +e
if command -v xvfb-run >/dev/null 2>&1; then
	xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --path . --script res://scripts/tests/run_tests.gd 2>&1 | tee "$LOG"
else
	"$GODOT" --headless --path . --script res://scripts/tests/run_tests.gd 2>&1 | tee "$LOG"
fi
status=${PIPESTATUS[0]}
set -e
chmod +x scripts/tests/harness_log_guard.sh
if ! scripts/tests/harness_log_guard.sh "$LOG"; then
	echo "run_tests: Godot logged script parse/load errors" >&2
	grep -E '^SCRIPT ERROR:|^   at: .*Parse Error|Failed to load script' "$LOG" || true
	exit 1
fi
if [ "$status" -ne 0 ]; then
	exit "$status"
fi
chmod +x scripts/tests/verify_no_old_name.sh
scripts/tests/verify_no_old_name.sh
chmod +x scripts/tests/verify_no_brain_terms.sh
scripts/tests/verify_no_brain_terms.sh
exit 0