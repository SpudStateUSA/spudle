#!/usr/bin/env python3
"""Confirm Spudle.exe embeds the repo Windows icon, not the Godot default."""
from __future__ import annotations

import hashlib
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

try:
    from PIL import Image
except ImportError:
    print("Pillow required: pip install pillow", file=sys.stderr)
    raise SystemExit(2)

try:
    import pefile
except ImportError:
    pefile = None  # type: ignore

# Godot 4 default project icon (gear), 16×16 center pixel — stable regression guard.
_GODOT_DEFAULT_16_CENTER = (113, 130, 152)


def _sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def _largest_frame(ico_path: Path) -> Image.Image:
    im = Image.open(ico_path)
    best: Image.Image | None = None
    best_area = 0
    try:
        for i in range(getattr(im, "n_frames", 1)):
            im.seek(i)
            frame = im.copy().convert("RGBA")
            area = frame.width * frame.height
            if area > best_area:
                best_area = area
                best = frame
    finally:
        im.close()
    if best is None:
        raise ValueError(f"no frames in {ico_path}")
    return best


def _center_pixel(img: Image.Image) -> tuple[int, int, int]:
    rgba = img.getpixel((img.width // 2, img.height // 2))
    return (int(rgba[0]), int(rgba[1]), int(rgba[2]))


def _resource_to_image(data: bytes) -> Image.Image | None:
    if data.startswith(b"\x89PNG\r\n\x1a\n"):
        from io import BytesIO

        return Image.open(BytesIO(data)).convert("RGBA")
    return _dib_to_image(data)


def _dib_to_image(data: bytes) -> Image.Image | None:
    if len(data) < 40:
        return None
    _, width, height, _, bpp = struct.unpack_from("<IiiHH", data, 0)
    if width <= 0 or height <= 1:
        return None
    height //= 2
    if bpp != 32:
        return None
    header = 40
    xor_size = width * height * 4
    if header + xor_size > len(data):
        return None
    xor = data[header : header + xor_size]
    img = Image.frombytes("RGBA", (width, height), xor)
    return img.transpose(Image.Transpose.FLIP_TOP_BOTTOM)


def _pe_icon_images(exe: Path) -> list[Image.Image]:
    if pefile is None:
        return []
    pe = pefile.PE(str(exe), fast_load=True)
    pe.parse_data_directories(directories=[pefile.DIRECTORY_ENTRY["IMAGE_DIRECTORY_ENTRY_RESOURCE"]])
    out: list[Image.Image] = []
    if not hasattr(pe, "DIRECTORY_ENTRY_RESOURCE"):
        return out
    for type_entry in pe.DIRECTORY_ENTRY_RESOURCE.entries:
        if type_entry.struct.Id != 3:
            continue
        for id_entry in type_entry.directory.entries:
            for res_entry in id_entry.directory.entries:
                offset = res_entry.data.struct.OffsetToData
                size = res_entry.data.struct.Size
                data = pe.get_data(offset, size)
                img = _resource_to_image(data)
                if img is not None:
                    out.append(img)
    return out


def _largest_image(images: list[Image.Image]) -> Image.Image | None:
    best: Image.Image | None = None
    best_area = 0
    for img in images:
        area = img.width * img.height
        if area > best_area:
            best_area = area
            best = img
    return best


def _extract_exe_icon_wrestool(exe: Path, out_ico: Path) -> bool:
    try:
        subprocess.run(
            ["wrestool", "-x", "--raw", "-t", "14", str(exe), "-o", str(out_ico)],
            check=True,
            capture_output=True,
        )
        return out_ico.is_file() and out_ico.stat().st_size > 0
    except (FileNotFoundError, subprocess.CalledProcessError):
        return False


def _exe_largest_frame(exe: Path) -> Image.Image | None:
    images = _pe_icon_images(exe)
    if images:
        return _largest_image(images)
    with tempfile.TemporaryDirectory() as td:
        extracted = Path(td) / "extracted.ico"
        if _extract_exe_icon_wrestool(exe, extracted):
            return _largest_frame(extracted)
    return None


def main() -> int:
    if len(sys.argv) < 3:
        print("usage: verify_windows_exe_icon.py Spudle.exe reference.ico", file=sys.stderr)
        return 2
    exe = Path(sys.argv[1])
    ref = Path(sys.argv[2])
    if not exe.is_file():
        print(f"missing exe {exe}", file=sys.stderr)
        return 2
    if not ref.is_file():
        print(f"missing reference icon {ref}", file=sys.stderr)
        return 2
    if pefile is None:
        print("pefile required: pip install pefile", file=sys.stderr)
        return 2

    ref_small = _largest_frame(ref).resize((16, 16), Image.Resampling.LANCZOS)
    ref_px = _center_pixel(ref_small)
    if ref_px == _GODOT_DEFAULT_16_CENTER:
        print("reference icon matches Godot default center pixel", file=sys.stderr)
        return 1

    exe_frame = _exe_largest_frame(exe)
    if exe_frame is None:
        print("PT9-9 verify: could not extract icon from exe", file=sys.stderr)
        return 1
    exe_small = exe_frame.resize((16, 16), Image.Resampling.LANCZOS)
    exe_px = _center_pixel(exe_small)
    if exe_px == _GODOT_DEFAULT_16_CENTER:
        print("PT9-9 verify: exe icon still Godot default", file=sys.stderr)
        return 1
    if exe_px != ref_px:
        print(f"PT9-9 verify: icon pixel mismatch exe={exe_px} ref={ref_px}", file=sys.stderr)
        return 1
    print(f"PT9-9 verify: OK center16={exe_px}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
