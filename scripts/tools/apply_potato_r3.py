#!/usr/bin/env python3
"""Apply approved Potato R3 PNGs: icons, farm pose, bust, coin, and plot sheet character swap."""
from __future__ import annotations

import hashlib
import shutil
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
PLOTS = ROOT / "assets" / "plots"
POSES = ROOT / "assets" / "poses"
PH = ROOT / "assets" / "placeholders"
COIN = ROOT / "assets" / "ui" / "coin"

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


def downscale_coin(src435: np.ndarray, coin_path: Path) -> None:
    old = load_rgba(coin_path)
    target = 256
    im = Image.fromarray(src435, "RGBA")
    scale = (target - 24) / max(im.width, im.height)
    nw = max(1, int(round(im.width * scale)))
    nh = max(1, int(round(im.height * scale)))
    scaled = im.resize((nw, nh), Image.LANCZOS)
    canvas = Image.new("RGBA", (target, target), (0, 0, 0, 0))
    ox = (target - nw) // 2
    oy = target - nh - 8
    canvas.paste(scaled, (ox, oy), scaled)
    arr = np.array(canvas)
    # bleed alpha edge like import fix_alpha_border
    alpha = arr[:, :, 3]
    solid = alpha >= 200
    from scipy import ndimage

    _, (iy, ix) = ndimage.distance_transform_edt(~solid, return_indices=True)
    t = alpha == 0
    arr[t, :3] = arr[iy, ix, :3][t]
    save_rgba(coin_path, arr)


def char_mask(frame: np.ndarray, planted: np.ndarray) -> np.ndarray:
    diff = np.abs(frame.astype(np.int16) - planted.astype(np.int16))
    mask = (diff[:, :, 3] > 24) | (diff[:, :, :3].sum(axis=2) > 90)
    return mask


def replace_character(
    frame: np.ndarray,
    planted: np.ndarray,
    new_src: np.ndarray,
    old_src: np.ndarray,
) -> np.ndarray:
    mask = char_mask(frame, planted)
    if not mask.any():
        return frame
    ys, xs = np.where(mask)
    y0, y1 = ys.min(), ys.max()
    x0, x1 = xs.min(), xs.max()
    bh, bw = y1 - y0 + 1, x1 - x0 + 1

    old_feet, old_cx = feet_mid(old_src)
    new_feet, new_cx = feet_mid(new_src)
    scale = bh / max(1, (old_feet - ys.min() + 8))
    im = Image.fromarray(new_src, "RGBA")
    nw = max(1, int(round(im.width * scale)))
    nh = max(1, int(round(im.height * scale)))
    scaled = np.array(im.resize((nw, nh), Image.LANCZOS).convert("RGBA"))
    s_feet, s_cx = feet_mid(scaled)

    out = frame.copy()
    out[mask] = planted[mask]

    paste_x = int(round(x0 + (old_cx - x0) - (s_cx)))
    paste_y = int(round(y1 - s_feet))

    x_start = max(0, paste_x)
    y_start = max(0, paste_y)
    x_end = min(256, paste_x + nw)
    y_end = min(256, paste_y + nh)
    sx0 = x_start - paste_x
    sy0 = y_start - paste_y
    sx1 = sx0 + (x_end - x_start)
    sy1 = sy0 + (y_end - y_start)
    patch = scaled[sy0:sy1, sx0:sx1]
    region = out[y_start:y_end, x_start:x_end].astype(np.float64)
    a = patch[:, :, 3:4] / 255.0
    rgb = patch[:, :, :3] * a + region[:, :, :3] * (1.0 - a)
    out[y_start:y_end, x_start:x_end, :3] = rgb.astype(np.uint8)
    out[y_start:y_end, x_start:x_end, 3] = np.maximum(
        out[y_start:y_end, x_start:x_end, 3], patch[:, :, 3]
    )
    return out


def bake_plot_sheets(new512: np.ndarray, old512: np.ndarray) -> None:
    planted = load_rgba(PLOTS / "plot_planted.png")
    for sheet_name in ("plot_grow.png", "plot_ready.png", "plot_harvest.png"):
        path = PLOTS / sheet_name
        strip = load_rgba(path)
        frames = []
        for i in range(strip.shape[1] // 256):
            fr = strip[:, i * 256 : (i + 1) * 256]
            frames.append(replace_character(fr, planted, new512, old512))
        save_rgba(path, np.concatenate(frames, axis=1))


def main() -> None:
    r3_dir = Path(sys.argv[1]) if len(sys.argv) > 1 else None
    if r3_dir is None:
        raise SystemExit("usage: apply_potato_r3.py <spudle-potato-r3-dir>")
    verify_tarball(r3_dir)

    src435 = r3_dir / "potato-fresh-r3-435.png"
    src512 = r3_dir / "potato-fresh-r3-512.png"
    src_master = r3_dir / "potato-fresh-r3-1024.png"

    old512 = load_rgba(POSES / "F1c_pose_512_1.png")
    new512 = load_rgba(src512)

    shutil.copy2(src435, PH / "potato_plain_potato.png")
    shutil.copy2(src512, POSES / "F1c_pose_512_1.png")
    shutil.copy2(src_master, PH / "potato_plain_potato_master_r3.png")

    make_bust(new512, PH / "potato_plain_potato_bust.png")
    downscale_coin(load_rgba(src435), COIN / "coin_potato.png")
    bake_plot_sheets(new512, old512)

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