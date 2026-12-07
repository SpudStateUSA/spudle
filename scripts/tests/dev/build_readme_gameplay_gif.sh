#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
FRAMES="$ROOT/docs/media/_gif_frames"
OUT="$ROOT/docs/media/readme-gameplay.gif"
COUNT="$(find "$FRAMES" -name 'frame_*.png' | wc -l)"
if [ "$COUNT" -lt 120 ]; then
	printf 'need frame sequence in %s (got %s)\n' "$FRAMES" "$COUNT" >&2
	exit 1
fi
ffmpeg -y -framerate 13 -i "$FRAMES/frame_%04d.png" \
	-vf "fps=13,scale=720:-1:flags=lanczos,split[s0][s1];[s0]palettegen=stats_mode=diff[p];[s1][p]paletteuse=dither=bayer:bayer_scale=5" \
	-loop 0 "$OUT"