#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
GODOT="${GODOT:-/tmp/godot/Godot_v4.7-stable_linux.x86_64}"
export SPUD_EXPORT_CHECK=1
/usr/bin/time -f "elapsed_sec=%e max_rss_kb=%M" \
  "$GODOT" --headless --path "$ROOT" -s res://scripts/tests/dev/bench_idle.gd 2>&1 | rg "BENCH_IDLE|elapsed_sec"
