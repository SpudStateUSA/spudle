#!/usr/bin/env python3
"""Copy coordinator uploads into icon/branding/ with stable repo names."""
from __future__ import annotations

import shutil
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
UPLOAD = Path("/home/ubuntu/.cursor/projects/agent-repos-spudpocalypse/uploads")
OUT = REPO / "icon" / "branding"

MAP = {
    "spudle-icon-v3-sky_72ac.png": "spudle-icon-1024.png",
    "spudle-icon-512_26bf.png": "spudle-icon-512.png",
    "spudle-icon-v3-sky_731d.ico": "spudle-icon-windows.ico",
}


def main() -> int:
    OUT.mkdir(parents=True, exist_ok=True)
    missing = [name for name in MAP if not (UPLOAD / name).is_file()]
    if missing:
        print("missing coordinator uploads:", ", ".join(missing), file=sys.stderr)
        print(f"expected under {UPLOAD}", file=sys.stderr)
        return 1
    for src_name, dst_name in MAP.items():
        shutil.copy2(UPLOAD / src_name, OUT / dst_name)
        print(f"staged {dst_name}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
