#!/usr/bin/env bash
# Regression guards for verify-spudle doctor exit codes and art-kit Quit check.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
DRIVE_SH="$ROOT/.cursor/skills/verify-spudle/drive.sh"
DRIVE_GD="$ROOT/.cursor/skills/verify-spudle/drive.gd"

exec 8>/tmp/spud-verify-tooling.lock
if ! flock -w 180 8; then
	echo "verify_spudle_drive_tooling: timed out waiting for /tmp/spud-verify-tooling.lock" >&2
	exit 1
fi

if ! grep -qE 'grep -q .*VERIFY FAIL' "$DRIVE_SH"; then
	echo "verify_spudle_drive_tooling: drive.sh must treat VERIFY FAIL log lines as exit 1" >&2
	exit 1
fi

if ! grep -q 'SPUD_VERIFY_PROBE_FAIL' "$DRIVE_GD"; then
	echo "verify_spudle_drive_tooling: drive.gd missing SPUD_VERIFY_PROBE_FAIL probe" >&2
	exit 1
fi
if ! grep -q 'Color("8a2f1f")' "$DRIVE_GD"; then
	echo "verify_spudle_drive_tooling: drive.gd Quit check must match ShellTheme danger fill 8a2f1f" >&2
	exit 1
fi
if grep -q 'Color("9b3a2e")' "$DRIVE_GD"; then
	echo "verify_spudle_drive_tooling: stale Quit danger color 9b3a2e still in drive.gd" >&2
	exit 1
fi

GODOT="${GODOT:-/tmp/godot/Godot_v4.7-stable_linux.x86_64}"
if [ ! -x "$GODOT" ] && [ -x /tmp/godot/Godot_v4.7-stable_linux.x86_64 ]; then
	GODOT=/tmp/godot/Godot_v4.7-stable_linux.x86_64
fi
if [ ! -x "$GODOT" ] && command -v godot >/dev/null 2>&1; then
	GODOT=godot
fi
if [ ! -x "$GODOT" ] && ! command -v godot >/dev/null 2>&1; then
	echo "verify_spudle_drive_tooling: skip live doctor probes (no Godot binary)" >&2
	echo "verify_spudle_drive_tooling ok (static)"
	exit 0
fi

export GODOT
PROBE_LOG="$(mktemp)"
set +e
SPUD_VERIFY_PROBE_FAIL=1 bash "$DRIVE_SH" doctor >"$PROBE_LOG" 2>&1
PROBE_EXIT=$?
set -e
if [ "$PROBE_EXIT" -eq 0 ]; then
	echo "verify_spudle_drive_tooling: probe fail must exit nonzero (got 0)" >&2
	tail -30 "$PROBE_LOG" >&2
	rm -f "$PROBE_LOG"
	exit 1
fi
if ! grep -q 'VERIFY FAIL probe fail' "$PROBE_LOG"; then
	echo "verify_spudle_drive_tooling: probe log missing VERIFY FAIL probe fail" >&2
	rm -f "$PROBE_LOG"
	exit 1
fi
rm -f "$PROBE_LOG"

DOCTOR_LOG="$(mktemp)"
set +e
env -u SPUD_VERIFY_PROBE_FAIL bash "$DRIVE_SH" doctor >"$DOCTOR_LOG" 2>&1
DOCTOR_EXIT=$?
set -e
if [ "$DOCTOR_EXIT" -ne 0 ]; then
	echo "verify_spudle_drive_tooling: doctor must pass on current tree (exit=$DOCTOR_EXIT)" >&2
	tail -40 "$DOCTOR_LOG" >&2
	rm -f "$DOCTOR_LOG"
	exit 1
fi
if grep -q '^VERIFY FAIL ' "$DOCTOR_LOG"; then
	echo "verify_spudle_drive_tooling: doctor log must not contain VERIFY FAIL" >&2
	grep '^VERIFY FAIL ' "$DOCTOR_LOG" >&2
	rm -f "$DOCTOR_LOG"
	exit 1
fi
if ! grep -q 'VERIFY doctor OK' "$DOCTOR_LOG"; then
	echo "verify_spudle_drive_tooling: doctor log missing VERIFY doctor OK" >&2
	rm -f "$DOCTOR_LOG"
	exit 1
fi
rm -f "$DOCTOR_LOG"

echo "verify_spudle_drive_tooling ok"