#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
MEDIA="$ROOT/docs/media"

run_section() {
	printf '=== %s ===\n' "$1"
}

fail() {
	printf 'README_MEDIA_GATE FAIL: %s\n' "$1" >&2
	exit 1
}

run_section "run_tests_ci.sh"
bash scripts/tests/run_tests_ci.sh

run_section "verify_harness_script_guard.sh (via run_tests_ci)"
test -f build/run_tests.log

run_section "verify-spudle drive doctor"
bash .cursor/skills/verify-spudle/drive.sh doctor

run_section "verify_readme_gameplay_media files"
for f in readme-farm.png readme-upgrades.png readme-research.png readme-collection.png readme-prestige.png readme-gameplay.gif; do
	test -f "$MEDIA/$f" || fail "missing $MEDIA/$f"
done

export ROOT
python3 - <<'PY'
import os, struct, subprocess, sys
from pathlib import Path

media = Path(os.environ["ROOT"]) / "docs/media"
files = [
    "readme-farm.png",
    "readme-upgrades.png",
    "readme-research.png",
    "readme-collection.png",
    "readme-prestige.png",
]
for name in files:
    p = media / name
    size = p.stat().st_size
    if size >= 1_500_000:
        sys.exit(f"{name} is {size} bytes (max 1.5MB)")
    data = p.read_bytes()
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        sys.exit(f"{name} is not PNG")
    w, h = struct.unpack(">II", data[16:24])
    if w < 1280:
        sys.exit(f"{name} width {w} < 1280")

gif = media / "readme-gameplay.gif"
gsize = gif.stat().st_size
if gsize >= 5_000_000:
    sys.exit(f"readme-gameplay.gif is {gsize} bytes (max 5MB)")
proc = subprocess.run(
    [
        "ffprobe",
        "-v",
        "error",
        "-select_streams",
        "v:0",
        "-show_entries",
        "stream=width,height,duration,r_frame_rate",
        "-of",
        "default=noprint_wrappers=1",
        str(gif),
    ],
    capture_output=True,
    text=True,
    check=True,
)
info = dict(
    line.split("=", 1)
    for line in proc.stdout.strip().splitlines()
    if "=" in line
)
dur = float(info.get("duration", "0"))
if dur < 10.0 or dur > 15.5:
    sys.exit(f"gif duration {dur}s outside 10-15s")
w = int(info.get("width", "0"))
if w < 640 or w > 800:
    sys.exit(f"gif width {w} expected ~720")
print("README_MEDIA_GATE png/gif checks ok")
PY

grep -q 'docs/media/readme-farm.png' README.md || fail 'README missing farm embed'
grep -q 'Built with Grok' README.md || fail 'README missing Built with Grok'
grep -qi 'grok' docs/CREDITS.md || fail 'CREDITS missing Grok mention'

run_section "README_MEDIA_GATE complete"
printf 'README_MEDIA_GATE ok\n'