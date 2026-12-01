#!/usr/bin/env bash
# Exit 1 when a Godot test log contains script parse/load errors (matches CI harness).
set -euo pipefail
log="${1:?log path required}"
if grep -E '^SCRIPT ERROR:|^   at: .*Parse Error|Failed to load script' "$log" | grep -q .; then
	exit 1
fi
exit 0