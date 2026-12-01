#!/usr/bin/env bash
# Self-test: harness_log_guard must fail on synthetic and real Godot script errors.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
GODOT="${GODOT:-godot}"
if [ -x /tmp/godot/Godot_v4.7-stable_linux.x86_64 ]; then
	GODOT=/tmp/godot/Godot_v4.7-stable_linux.x86_64
fi
GUARD="$ROOT/scripts/tests/harness_log_guard.sh"
chmod +x "$GUARD"

TMP=$(mktemp)
trap 'rm -f "$TMP"' EXIT
echo "OK 1 tests" >"$TMP"
"$GUARD" "$TMP"
echo "SCRIPT ERROR: deliberate harness self-test" >>"$TMP"
if "$GUARD" "$TMP"; then
	echo "harness guard should reject SCRIPT ERROR lines" >&2
	exit 1
fi

PROBE_LOG=$(mktemp)
trap 'rm -f "$TMP" "$PROBE_LOG"' EXIT
set +e
"$GODOT" --headless --path . --script res://scripts/tests/dev/run_harness_broken_probe.gd 2>&1 | tee "$PROBE_LOG" >/dev/null
set -e
if "$GUARD" "$PROBE_LOG"; then
	echo "harness guard should reject broken script probe log" >&2
	grep -E 'SCRIPT ERROR:|Parse Error|Failed to load script' "$PROBE_LOG" || cat "$PROBE_LOG"
	exit 1
fi
echo "verify_harness_script_guard ok"