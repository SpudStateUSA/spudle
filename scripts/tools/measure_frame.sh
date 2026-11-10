#!/usr/bin/env bash
# Repeat the idle-farm frame probe. Prints BENCH_FRAME lines and a machine header.
# Usage: measure_frame.sh <playing|fresh|empty> <headless|windowed> <runs>
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
GODOT="${GODOT:-/tmp/godot/Godot_v4.7-stable_linux.x86_64}"
MODE="${1:-playing}"
SURFACE="${2:-headless}"
RUNS="${3:-5}"
FRAMES="${SPUD_BENCH_FRAMES:-600}"
WARMUP="${SPUD_BENCH_WARMUP:-180}"
if [ ! -x "$GODOT" ]; then
	printf 'BENCH_FRAME fail=godot_missing path=%s\n' "$GODOT" >&2
	exit 1
fi
case "$MODE" in
	playing|fresh|empty|work|empty_work|sections) ;;
	*) printf 'BENCH_FRAME fail=bad_mode %s\n' "$MODE" >&2; exit 2 ;;
esac
case "$SURFACE" in
	headless|windowed) ;;
	*) printf 'BENCH_FRAME fail=bad_surface %s\n' "$SURFACE" >&2; exit 2 ;;
esac

printf 'BENCH_HOST utc=%s nproc=%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$(nproc)"
uptime
printf 'BENCH_CMD mode=%s surface=%s runs=%s frames=%s warmup=%s godot=%s\n' \
	"$MODE" "$SURFACE" "$RUNS" "$FRAMES" "$WARMUP" "$("$GODOT" --version)"

if [ ! -f "$ROOT/.godot/global_script_class_cache.cfg" ]; then
	printf 'BENCH_IMPORT\n'
	"$GODOT" --headless --path "$ROOT" --import --quit
fi

exec 9>/tmp/spud-bench.lock
if ! flock -n 9; then
	printf 'BENCH_FRAME fail=lock_held\n' >&2
	exit 2
fi

XVFB_PID=""
cleanup() {
	if [ -n "${GODOT_PID:-}" ] && kill -0 "$GODOT_PID" 2>/dev/null; then
		kill "$GODOT_PID" 2>/dev/null || true
		wait "$GODOT_PID" 2>/dev/null || true
	fi
	if [ -n "$XVFB_PID" ] && kill -0 "$XVFB_PID" 2>/dev/null; then
		kill "$XVFB_PID" 2>/dev/null || true
		wait "$XVFB_PID" 2>/dev/null || true
	fi
}
trap cleanup EXIT

if [ "$SURFACE" = "windowed" ]; then
	Xvfb :78 -screen 0 3840x2160x24 -ac +extension GLX +render -noreset >/tmp/spud-bench-xvfb.log 2>&1 &
	XVFB_PID="$!"
	sleep 0.4
	export DISPLAY=:78
	export LIBGL_ALWAYS_SOFTWARE=1
fi

run_once() {
	local run="$1"
	local home="/tmp/spud-bench-home-$$-$run"
	rm -rf "$home"
	mkdir -p "$home"
	local log="/tmp/spud-bench-$MODE-$SURFACE-$run.log"
	local args=(--path "$ROOT" --audio-driver Dummy -s res://scripts/tests/dev/bench_frame.gd)
	if [ "$SURFACE" = "headless" ]; then
		args=(--headless "${args[@]}")
	else
		args=(--display-driver x11 "${args[@]}")
	fi
	set +e
	SPUD_BENCH_MODE="$MODE" \
	SPUD_BENCH_SURFACE="$SURFACE" \
	SPUD_BENCH_FRAMES="$FRAMES" \
	SPUD_BENCH_WARMUP="$WARMUP" \
	XDG_DATA_HOME="$home" \
	XDG_CONFIG_HOME="$home" \
	timeout 90 "$GODOT" "${args[@]}" >"$log" 2>&1
	local status=$?
	set -e
	local errors
	errors="$(grep -E 'SCRIPT ERROR|ERROR:' "$log" | grep -v 'resources still in use at exit' | wc -l | tr -d ' ' || true)"
	printf 'BENCH_RUN mode=%s surface=%s run=%s exit=%s log_errors=%s log=%s\n' \
		"$MODE" "$SURFACE" "$run" "$status" "$errors" "$log"
	grep 'BENCH_FRAME' "$log" || true
	if [ "$errors" != "0" ]; then
		printf 'BENCH_ERRORS run=%s\n' "$run"
		grep -E 'SCRIPT ERROR|ERROR:' "$log" | grep -v 'resources still in use at exit' || true
	fi
	rm -rf "$home"
	if [ "$status" -ne 0 ]; then
		return "$status"
	fi
}

for run in $(seq 1 "$RUNS"); do
	run_once "$run"
done
