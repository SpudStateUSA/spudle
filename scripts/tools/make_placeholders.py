#!/usr/bin/env python3
"""Draw smooth cartoon placeholders. No imported art and no pixel grid."""

import json
import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ICONS = ROOT / "assets" / "placeholders"
ANIMS = ICONS / "anim"
DOCS = ROOT / "docs"
FRAME = 256

STATES = [
    ("idle", 6, 6, True),
    ("grow", 6, 8, False),
    ("ready", 6, 8, True),
    ("harvest", 6, 12, False),
    ("walk", 6, 8, True),
    ("attack", 6, 10, False),
    ("hit", 6, 10, False),
    ("death", 6, 6, False),
]

TYPES = [
    {
        "id": "shambler_russet",
        "name": "Shambler Russet",
        "family": "russet",
        "body": (176, 148, 86),
        "spot": (132, 108, 58),
        "leaf": (96, 122, 64),
    },
    {
        "id": "red_rot",
        "name": "Red Rot",
        "family": "red",
        "body": (176, 104, 84),
        "spot": (132, 64, 58),
        "leaf": (122, 86, 64),
    },
    {
        "id": "sweet_ghoul",
        "name": "Sweet Ghoul",
        "family": "sweet",
        "body": (196, 146, 92),
        "spot": (150, 112, 148),
        "leaf": (112, 96, 150),
    },
    {
        "id": "sleepy_russet",
        "name": "Sleepy Russet",
        "family": "russet",
        "playable": True,
        "body": (168, 154, 196),
        "spot": (120, 108, 150),
        "leaf": (98, 110, 72),
    },
    {
        "id": "tart_rot",
        "name": "Tart Rot",
        "family": "red",
        "playable": True,
        "body": (214, 168, 48),
        "spot": (176, 92, 40),
        "leaf": (150, 140, 48),
    },
    {
        "id": "grave_crumble",
        "name": "Grave Crumble",
        "family": "russet",
        "playable": True,
        "body": (132, 112, 96),
        "spot": (90, 78, 68),
        "leaf": (86, 96, 64),
    },
    {
        "id": "night_yam",
        "name": "Night Yam",
        "family": "sweet",
        "playable": True,
        "body": (92, 62, 120),
        "spot": (168, 120, 64),
        "leaf": (70, 86, 120),
    },
    {
        "id": "grub_scarecrow",
        "name": "Payroll Scarecrow",
        "family": "scarecrow",
        "playable": False,
        "prop": "hat",
        "body": (196, 176, 96),
        "spot": (140, 116, 62),
        "leaf": (92, 64, 48),
    },
    {
        "id": "marrow_gardener",
        "name": "Cross Gardener",
        "family": "gardener",
        "playable": False,
        "prop": "hat",
        "body": (96, 122, 78),
        "spot": (64, 86, 52),
        "leaf": (48, 72, 40),
    },
    {
        "id": "bilge_beekeeper",
        "name": "Orchard Keeper",
        "family": "keeper",
        "playable": False,
        "prop": "veil",
        "body": (214, 184, 96),
        "spot": (72, 64, 48),
        "leaf": (90, 78, 40),
    },
    {
        "id": "fen_wader",
        "name": "Fen Wader",
        "family": "fen",
        "playable": False,
        "prop": "veil",
        "body": (78, 120, 112),
        "spot": (48, 78, 72),
        "leaf": (64, 96, 70),
    },
    {
        "id": "wick_lamp",
        "name": "Wick Lamp",
        "family": "fen",
        "playable": False,
        "prop": "hat",
        "body": (196, 140, 64),
        "spot": (140, 78, 36),
        "leaf": (92, 72, 40),
    },
    {
        "id": "kiln_tender",
        "name": "Kiln Tender",
        "family": "cinder",
        "playable": False,
        "prop": "hat",
        "body": (168, 78, 52),
        "spot": (92, 42, 36),
        "leaf": (64, 48, 40),
    },
    {
        "id": "ash_porter",
        "name": "Ash Porter",
        "family": "cinder",
        "playable": False,
        "prop": "veil",
        "body": (120, 112, 108),
        "spot": (72, 68, 64),
        "leaf": (80, 76, 70),
    },
]

OUTLINE = (42, 32, 28)
HIGHLIGHT = (228, 206, 160)


def chunk(tag: bytes, data: bytes) -> bytes:
    return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)


def write_png(path: Path, pixels: list) -> None:
    height = len(pixels)
    width = len(pixels[0])
    raw = b"".join(b"\x00" + bytes(channel for px in row for channel in px) for row in pixels)
    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(png)


def blank(w: int, h: int):
    return [[(0, 0, 0, 0) for _ in range(w)] for _ in range(h)]


def clamp(v: float, lo: float = 0.0, hi: float = 1.0) -> float:
    return lo if v < lo else hi if v > hi else v


def smooth(edge0: float, edge1: float, x: float) -> float:
    span = edge1 - edge0
    if span == 0:
        return 0.0 if x < edge0 else 1.0
    t = clamp((x - edge0) / span)
    return t * t * (3.0 - 2.0 * t)


def over(dst, src, cover: float):
    if cover <= 0.01:
        return dst
    cover = 1.0 if cover > 1 else cover
    sa = cover * (src[3] / 255.0) if len(src) == 4 else cover
    if sa <= 0:
        return dst
    da = dst[3] / 255.0
    out_a = sa + da * (1.0 - sa)
    if out_a <= 0:
        return (0, 0, 0, 0)
    out = []
    for i in range(3):
        out.append(int((src[i] * sa + dst[i] * da * (1.0 - sa)) / out_a))
    out.append(int(out_a * 255))
    return tuple(out)


def ellipse(img, cx, cy, rx, ry, color, aa=1.6) -> None:
    if rx <= 0 or ry <= 0:
        return
    x0 = max(0, int(cx - rx - aa - 1))
    x1 = min(len(img[0]) - 1, int(cx + rx + aa + 1))
    y0 = max(0, int(cy - ry - aa - 1))
    y1 = min(len(img) - 1, int(cy + ry + aa + 1))
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            dx = (x - cx) / rx
            dy = (y - cy) / ry
            dist = (dx * dx + dy * dy) ** 0.5
            cover = 1.0 - smooth(1.0 - aa / max(rx, ry), 1.0 + aa / max(rx, ry), dist)
            if cover > 0:
                img[y][x] = over(img[y][x], color, cover)


def disc(img, cx, cy, r, color) -> None:
    ellipse(img, cx, cy, r, r, color, 1.4)


def potato(body, spot, leaf, scale=1.0, lift=0.0, lean=0.0, squash=1.0, fade=1.0, flash=False, prop="none"):
    img = blank(FRAME, FRAME)
    fill = HIGHLIGHT if flash else body
    alpha = int(255 * clamp(fade))
    body_c = (*fill, alpha)
    spot_c = (*spot, alpha)
    leaf_c = (*leaf, alpha)
    outline = (*OUTLINE, alpha)
    hi = (*HIGHLIGHT, int(alpha * 0.85))
    eye = (244, 236, 220, alpha)
    pupil = (42, 32, 28, alpha)
    feet = 248.0
    ry = 86.0 * scale * squash
    rx = 74.0 * scale / max(0.65, squash)
    cy = feet - ry - lift
    cx = 128.0 + lean
    ellipse(img, cx, cy, rx + 7, ry + 7, outline)
    ellipse(img, cx, cy, rx, ry, body_c)
    ellipse(img, cx - rx * 0.28, cy - ry * 0.32, rx * 0.38, ry * 0.22, hi)
    ellipse(img, cx + rx * 0.22, cy + ry * 0.08, rx * 0.16, ry * 0.12, spot_c)
    ellipse(img, cx - rx * 0.05, cy - ry * 0.95, 10 * scale, 16 * scale, leaf_c)
    if scale > 0.45:
        eye_y = cy - ry * 0.08
        disc(img, cx - 22 * scale, eye_y, 12 * scale, eye)
        disc(img, cx + 20 * scale, eye_y + 2, 10 * scale, eye)
        disc(img, cx - 20 * scale, eye_y + 1, 5 * scale, pupil)
        disc(img, cx + 22 * scale, eye_y + 3, 4 * scale, pupil)
        ellipse(img, cx + 2, cy + ry * 0.28, 16 * scale, 7 * scale, outline)
        ellipse(img, cx + 2, cy + ry * 0.26, 12 * scale, 4 * scale, (120, 64, 58, alpha))
    if prop == "hat":
        ellipse(img, cx, cy - ry - 6 * scale, 30 * scale, 8 * scale, outline)
        ellipse(img, cx, cy - ry - 12 * scale, 18 * scale, 10 * scale, (92, 64, 48, alpha))
    elif prop == "veil":
        ellipse(img, cx, cy - ry * 0.15, rx * 0.95, ry * 0.5, (244, 236, 214, int(alpha * 0.45)))
    return img


def frame_for(kind, index, spec):
    t = index / 5.0
    body, spot, leaf = spec["body"], spec["spot"], spec["leaf"]
    prop = spec.get("prop", "none")
    if kind == "idle":
        return potato(body, spot, leaf, squash=1.0 + (0.04 if index % 2 else -0.03), lean=(index - 2.5) * 1.2, prop=prop)
    if kind == "grow":
        return potato(body, spot, leaf, scale=0.35 + 0.65 * t, prop=prop)
    if kind == "ready":
        return potato(body, spot, leaf, lift=abs(index - 2.5) * 6.0, prop=prop)
    if kind == "harvest":
        return potato(body, spot, leaf, lift=index * 10.0, fade=1.0 - t * 0.75, prop=prop)
    if kind == "walk":
        return potato(body, spot, leaf, lean=-10 if index < 3 else 10, lift=(index % 2) * 4, prop=prop)
    if kind == "attack":
        return potato(body, spot, leaf, lean=8 + t * 16, scale=1.0 + t * 0.06, prop=prop)
    if kind == "hit":
        return potato(body, spot, leaf, lean=-index * 4, flash=index % 2 == 0, prop=prop)
    return potato(body, spot, leaf, scale=1.0 - t * 0.45, lift=-t * 10, squash=1.0 - t * 0.35, fade=1.0 - t * 0.7, prop=prop)


def strip(kind, spec, count):
    frames = [frame_for(kind, i, spec) for i in range(count)]
    img = blank(FRAME * count, FRAME)
    for i, frame in enumerate(frames):
        for y in range(FRAME):
            row = img[y]
            src = frame[y]
            base = i * FRAME
            for x in range(FRAME):
                row[base + x] = src[x]
    return img


def diamond(w, h):
    img = blank(w, h)
    cx = (w - 1) / 2.0
    cy = (h - 1) / 2.0
    top = (122, 96, 64, 255)
    side = (86, 66, 46, 255)
    outline = (*OUTLINE, 255)
    for y in range(h):
        for x in range(w):
            d = abs(x - cx) / cx + abs(y - cy) / cy
            if d > 1.04:
                continue
            cover = 1.0 - smooth(0.9, 1.02, d)
            fill = top if y < cy + 4 else side
            edge = smooth(0.86, 0.98, d)
            color = tuple(int(fill[i] * (1 - edge) + outline[i] * edge) for i in range(3)) + (255,)
            img[y][x] = over(img[y][x], color, cover)
    return img


def brain():
    img = blank(64, 64)
    ellipse(img, 32, 34, 26, 22, (168, 96, 112, 255))
    ellipse(img, 24, 30, 10, 8, (196, 130, 142, 255))
    ellipse(img, 40, 32, 9, 7, (150, 78, 96, 255))
    return img


def coin():
    img = blank(64, 64)
    disc(img, 32, 32, 24, (196, 156, 78, 255))
    disc(img, 32, 32, 16, (214, 184, 110, 255))
    return img


def downscale(img, factor):
    h = len(img) // factor
    w = len(img[0]) // factor
    out = blank(w, h)
    for y in range(h):
        for x in range(w):
            acc = [0, 0, 0, 0]
            n = 0
            for oy in range(factor):
                for ox in range(factor):
                    px = img[y * factor + oy][x * factor + ox]
                    for i in range(4):
                        acc[i] += px[i]
                    n += 1
            out[y][x] = tuple(v // n for v in acc)
    return out


def _blank_row(spec, states):
    return {
        "id": spec["id"],
        "name": spec["name"],
        "family": spec["family"],
        "playable": spec.get("playable", True),
        "parents": [],
        "animations": {"frame_size": FRAME, "pivot": [FRAME // 2, FRAME], "states": states},
    }


def main() -> None:
    ICONS.mkdir(parents=True, exist_ok=True)
    ANIMS.mkdir(parents=True, exist_ok=True)
    write_png(ICONS / "soil.png", diamond(512, 256))
    write_png(ICONS / "brain.png", brain())
    write_png(ICONS / "coin.png", coin())
    drawn = {}
    sheet = None
    write_png(
        ICONS / "potato_roster_silhouette.png",
        downscale(potato((108, 96, 86), (80, 70, 62), (72, 72, 72), scale=1.0), 2),
    )
    for spec in TYPES:
        icon = frame_for("idle", 0, spec)
        write_png(ICONS / f"potato_{spec['id']}.png", icon)
        states = {}
        for state_name, count, fps, loop in STATES:
            print("drawing", spec["id"], state_name)
            frame_strip = strip(state_name, spec, count)
            write_png(ANIMS / f"{spec['id']}_{state_name}.png", frame_strip)
            states[state_name] = {
                "strip": f"res://assets/placeholders/anim/{spec['id']}_{state_name}.png",
                "frames": count,
                "fps": fps,
                "loop": loop,
            }
            if spec["id"] == "shambler_russet":
                small = downscale(frame_strip, 4)
                if sheet is None:
                    sheet = blank(small[0].__len__(), len(small) * len(STATES))
                row_i = [name for name, *_ in STATES].index(state_name)
                for y, row in enumerate(small):
                    sheet[row_i * len(small) + y] = row
        drawn[spec["id"]] = states
    catalog_path = ROOT / "data" / "zombie_types.json"
    existing = []
    if catalog_path.exists():
        existing = json.loads(catalog_path.read_text())
    catalog = []
    seen = set()
    for row in existing:
        spec = next((item for item in TYPES if item["id"] == row["id"]), None)
        if spec is not None:
            row["animations"] = {
                "frame_size": FRAME,
                "pivot": [FRAME // 2, FRAME],
                "states": drawn[spec["id"]],
            }
        catalog.append(row)
        seen.add(row["id"])
    for spec in TYPES:
        if spec["id"] in seen:
            continue
        catalog.append(_blank_row(spec, drawn[spec["id"]]))
    catalog_path.write_text(json.dumps(catalog, indent=2) + "\n")
    if sheet is not None:
        DOCS.mkdir(parents=True, exist_ok=True)
        write_png(DOCS / "anim_preview_strip.png", sheet)
    print("wrote cartoon placeholders")


if __name__ == "__main__":
    main()
