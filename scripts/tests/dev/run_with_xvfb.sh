#!/usr/bin/env bash
# Run a Godot one-shot script with an off-screen X11 display (for screenshots).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
GODOT="${GODOT:-/tmp/godot/Godot_v4.7-stable_linux.x86_64}"
SCRIPT="${1:?usage: run_with_xvfb.sh res://scripts/...}"
PORT="${SPUD_XVFB_DISPLAY:-99}"
GEOM="${SPUD_XVFB_GEOM:-3840x2160x24}"

if [ ! -x "$GODOT" ]; then
	printf 'missing godot at %s\n' "$GODOT" >&2
	exit 1
fi

exec 9>/tmp/spud-xvfb-capture.lock
flock -n 9 || { printf 'another xvfb capture holds the lock\n' >&2; exit 2; }

TMP="/tmp/spud-xvfb-capture-$$"
mkdir -p "$TMP"
Xvfb ":$PORT" -screen 0 "$GEOM" -ac +extension GLX +render -noreset >"$TMP/xvfb.log" 2>&1 &
XVFB_PID="$!"
export DISPLAY=":$PORT"
export LIBGL_ALWAYS_SOFTWARE="${LIBGL_ALWAYS_SOFTWARE:-1}"
# Match proof tooling: skip saves and use capture-safe sim (see shell.gd).
export SPUD_CAPTURE="${SPUD_CAPTURE:-1}"
sleep 0.45

cleanup() {
	if kill -0 "$XVFB_PID" 2>/dev/null; then
		kill "$XVFB_PID" 2>/dev/null || true
		wait "$XVFB_PID" 2>/dev/null || true
	fi
	rm -rf "$TMP"
}
trap cleanup EXIT

"$GODOT" --path "$ROOT" --audio-driver Dummy --display-driver x11 --script "$SCRIPT" "$@"
status=$?
exit "$status"
