#!/usr/bin/env python3
"""Apply approved Potato R3 PNGs: icons, farm pose, bust, and archived master."""
from __future__ import annotations

import hashlib
import shutil
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
POSES = ROOT / "assets" / "poses"
PH = ROOT / "assets" / "placeholders"

R3_435_SHA = "62376a59152138be733fca5b9431029c09ed64b7c13f2619cf499d8c4649c4fb"
R3_512_SHA = "e11fd8c7f8f31bd2d36e56503052b7044d655df36d796fddee627f32d04b11ed"
R3_MASTER_SHA = "340f0e3244a8dcb9d2877126c360e3f3eaf8851a98ac5d3b175b29d15598db99"

FEET_512_Y = 495
MID_512_X = 255
FEET_435_Y = 434
MID_435_X = 216


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def feet_mid(image: np.ndarray) -> tuple[int, float]:
    h, w = image.shape[:2]
    alpha = image[:, :, 3]
    x0, x1 = int(w * 0.35), int(w * 0.65)
    feet = -1
    for y in range(h - 1, -1, -1):
        if (alpha[y, x0:x1] > 40).any():
            feet = y
            break
    ys, xs = np.nonzero(alpha > 40)
    if len(ys) == 0:
        return feet, w / 2.0
    return feet, float(xs.min() + xs.max()) / 2.0


def load_rgba(path: Path) -> np.ndarray:
    return np.array(Image.open(path).convert("RGBA"))


def save_rgba(path: Path, arr: np.ndarray) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(arr.astype(np.uint8), "RGBA").save(path, optimize=True)


def verify_tarball(r3_dir: Path) -> None:
    for name, expected in [
        ("potato-fresh-r3-435.png", R3_435_SHA),
        ("potato-fresh-r3-512.png", R3_512_SHA),
        ("potato-fresh-r3-1024.png", R3_MASTER_SHA),
    ]:
        p = r3_dir / name
        got = sha256_file(p)
        if got != expected:
            raise SystemExit(f"SHA256 mismatch for {name}: got {got}")


def make_bust(src512: np.ndarray, out: Path) -> None:
    h = src512.shape[0]
    side = int(round(0.64 * h))
    feet, cx = feet_mid(src512)
    pad = np.zeros((h + 2 * side, src512.shape[1] + 2 * side, 4), dtype=np.uint8)
    pad[side : side + h, side : side + src512.shape[1]] = src512
    x0 = int(round(cx + side - side / 2))
    y0 = side - int(0.03 * h)
    crop = pad[y0 : y0 + side, x0 : x0 + side]
    im = Image.fromarray(crop, "RGBA")
    bust = np.array(im.resize((256, 256), Image.LANCZOS).convert("RGBA"))
    save_rgba(out, bust)


def main() -> None:
    r3_dir = Path(sys.argv[1]) if len(sys.argv) > 1 else None
    if r3_dir is None:
        raise SystemExit("usage: apply_potato_r3.py <spudle-potato-r3-dir>")
    verify_tarball(r3_dir)

    src435 = r3_dir / "potato-fresh-r3-435.png"
    src512 = r3_dir / "potato-fresh-r3-512.png"
    src_master = r3_dir / "potato-fresh-r3-1024.png"

    new512 = load_rgba(src512)

    shutil.copy2(src435, PH / "potato_plain_potato.png")
    shutil.copy2(src512, POSES / "F1c_pose_512_1.png")
    shutil.copy2(src_master, PH / "potato_plain_potato_master_r3.png")

    make_bust(new512, PH / "potato_plain_potato_bust.png")

    for path, feet_y, mid_x in [
        (PH / "potato_plain_potato.png", FEET_435_Y, MID_435_X),
        (POSES / "F1c_pose_512_1.png", FEET_512_Y, MID_512_X),
    ]:
        img = load_rgba(path)
        fy, mx = feet_mid(img)
        if fy != feet_y or abs(mx - mid_x) > 1.0:
            raise SystemExit(f"feet anchor drift on {path.name}: feet {fy} mid {mx}")


if __name__ == "__main__":
    main()