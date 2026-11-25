#!/usr/bin/env python3
"""Copy coordinator face-close-up uploads into assets/branding/ with stable repo names."""
from __future__ import annotations

import hashlib
import os
import shutil
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
UPLOAD = Path(os.environ.get("SPUDLE_BRANDING_UPLOAD", str(REPO / "uploads")))
OUT = REPO / "assets" / "branding"

MAP = {
    "spudle-icon-1024_d4ff.png": "spudle-icon-1024.png",
    "spudle-icon-512_2abc.png": "spudle-icon-512.png",
    "spudle-icon_fb1b.ico": "spudle-icon.ico",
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
    ico = OUT / "spudle-icon.ico"
    digest = hashlib.sha256(ico.read_bytes()).hexdigest()
    (OUT / "spudle-icon.ico.sha256").write_text(digest + "\n")
    print(f"wrote spudle-icon.ico.sha256 {digest}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
