#!/usr/bin/env bash
# Drive the Spudle window. See SKILL.md in this directory.
set -euo pipefail

if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
	printf 'usage: drive.sh <doctor|harvest|milestone|crew|rebirth|playtest|tutorial> [1280x720|1920x1080|2560x1440|3840x2160]\n' >&2
	exit 2
fi

JOURNEY="$1"
SIZE="${2:-1280x720}"
case "$JOURNEY" in
	doctor|harvest|milestone|crew|rebirth|playtest|tutorial) ;;
	*) printf 'VERIFY FAIL unknown journey %s\n' "$JOURNEY" >&2; exit 2 ;;
esac
case "$SIZE" in
	1280x720|1920x1080|2560x1440|3840x2160) ;;
	*) printf 'VERIFY FAIL unknown size %s\n' "$SIZE" >&2; exit 2 ;;
esac

ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
GODOT="${GODOT:-/tmp/godot/Godot_v4.7-stable_linux.x86_64}"
if [ ! -x "$GODOT" ]; then
	printf 'VERIFY FAIL godot binary missing at %s\n' "$GODOT" >&2
	exit 1
fi

exec 9>/tmp/spud-verify.lock
if ! flock -n 9; then
	printf 'VERIFY FAIL another drive holds /tmp/spud-verify.lock\n' >&2
	exit 2
fi

RUN_ID="$$"
OUT="${SPUD_VERIFY_OUT:-/tmp/spud-verify-evidence-$RUN_ID}"
export XDG_DATA_HOME="/tmp/spud-verify-home-$RUN_ID"
export XDG_CONFIG_HOME="$XDG_DATA_HOME"
export SPUD_VERIFY_OUT="$OUT"
export SPUD_VERIFY_JOURNEY="$JOURNEY"
export SPUD_VERIFY_SIZE="$SIZE"
unset SPUD_CAPTURE || true
mkdir -p "$OUT" "$XDG_DATA_HOME"

if ! command -v Xvfb >/dev/null 2>&1; then
	printf 'VERIFY FAIL Xvfb is not installed\n' >&2
	exit 1
fi

# Always use a private 4K screen. An inherited DISPLAY can be smaller, and then
# Video will not offer 3840x2160. Pick a display per run so stale :77 servers
# cannot make the next drive attach to the wrong X screen.
DISPLAY_NUM=$(( (RUN_ID + RANDOM) % 50 + 80 ))
export DISPLAY=":${DISPLAY_NUM}"

XVFB_PID=""
for _try in 1 2 3 4 5; do
	if [ -n "$XVFB_PID" ] && kill -0 "$XVFB_PID" 2>/dev/null; then
		kill "$XVFB_PID" 2>/dev/null || true
		wait "$XVFB_PID" 2>/dev/null || true
		XVFB_PID=""
	fi
	if Xvfb "$DISPLAY" -screen 0 3840x2160x24 -ac +extension GLX +render -noreset >"$OUT/xvfb.log" 2>&1 &
	then
		XVFB_PID="$!"
		sleep 0.35
		if kill -0 "$XVFB_PID" 2>/dev/null; then
			break
		fi
	fi
	DISPLAY_NUM=$(( (DISPLAY_NUM + 1) % 50 + 80 ))
	export DISPLAY=":${DISPLAY_NUM}"
done
if [ -z "$XVFB_PID" ] || ! kill -0 "$XVFB_PID" 2>/dev/null; then
	printf 'VERIFY FAIL could not start Xvfb on %s\n' "$DISPLAY" >&2
	exit 1
fi
export LIBGL_ALWAYS_SOFTWARE=1

cleanup() {
	if [ -n "${GODOT_PID:-}" ] && kill -0 "$GODOT_PID" 2>/dev/null; then
		kill "$GODOT_PID" 2>/dev/null || true
		wait "$GODOT_PID" 2>/dev/null || true
	fi
	if [ -n "$XVFB_PID" ] && kill -0 "$XVFB_PID" 2>/dev/null; then
		kill "$XVFB_PID" 2>/dev/null || true
		wait "$XVFB_PID" 2>/dev/null || true
	fi
	rm -rf "$XDG_DATA_HOME"
}
trap cleanup EXIT

case "$JOURNEY" in
	doctor) LIMIT=45 ;;
	harvest) LIMIT=150 ;;
	playtest) LIMIT=150 ;;
	tutorial) LIMIT=120 ;;
	rebirth) LIMIT=90 ;;
	crew) LIMIT=720 ;;
	milestone) LIMIT=720 ;;
esac

if [ ! -f "$ROOT/.godot/global_script_class_cache.cfg" ]; then
	printf 'VERIFY import\n'
	"$GODOT" --headless --path "$ROOT" --import --quit >"$OUT/import.log" 2>&1
fi

printf 'VERIFY evidence %s\n' "$OUT"
set +e
timeout "$LIMIT" "$GODOT" --path "$ROOT" --audio-driver Dummy --display-driver x11 \
	--script "$ROOT/.cursor/skills/verify-spudle/drive.gd" \
	>"$OUT/drive.log" 2>&1 &
GODOT_PID="$!"
wait "$GODOT_PID"
status=$?
GODOT_PID=""
set -e
cat "$OUT/drive.log"
if grep -q '^VERIFY FAIL ' "$OUT/drive.log"; then
	status=1
fi
if [ "$status" -eq 124 ]; then
	printf 'VERIFY FAIL timed out after %ss\n' "$LIMIT"
	exit 1
fi
exit "$status"
