#!/usr/bin/env bash
# Install approved farm plate into assets/farm/farm_background.png.
# Expected bytes SHA256: 04bcb98f1193a8666a2a20af80ae507e7c89e52533726e67206613b1af87e498
#
# Authoritative copy for workers (cross-sync): Agent Store
#   <store>/media/m7/farm-original.png
# (use: cp "$STORE/farm-original.png" "$ROOT/assets/farm/farm_background.png" && sha256sum …)
# Optional: coordinator zip handoff (must contain farm.png with the same hash).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ZIP="${1:-$HOME/.cursor/projects/agent-repos-spudpocalypse/uploads/farm-original-handoff_9387.zip}"
EXPECTED="04bcb98f1193a8666a2a20af80ae507e7c89e52533726e67206613b1af87e498"
TMP="$(mktemp -d)"
cleanup() { rm -rf "$TMP"; }
trap cleanup EXIT

if [ ! -f "$ZIP" ]; then
	printf 'handoff zip not found: %s\n' "$ZIP" >&2
	printf 'Place farm-original-handoff_9387.zip there or pass the zip path as $1\n' >&2
	exit 1
fi

unzip -q -d "$TMP" "$ZIP" farm.png
SHA="$(sha256sum "$TMP/farm.png" | awk '{print $1}')"
if [ "$SHA" != "$EXPECTED" ]; then
	printf 'farm.png sha256 mismatch\n  got:      %s\n  expected: %s\n' "$SHA" "$EXPECTED" >&2
	exit 2
fi

mkdir -p "$ROOT/assets/farm"
cp -f "$TMP/farm.png" "$ROOT/assets/farm/farm_background.png"
printf 'installed %s\n' "$ROOT/assets/farm/farm_background.png"
sha256sum "$ROOT/assets/farm/farm_background.png"
printf 'Reimport in Godot editor or: godot --headless --editor --path %s --quit-after 30\n' "$ROOT"
