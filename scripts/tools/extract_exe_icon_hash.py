#!/usr/bin/env python3
"""Print SHA-256 of the largest icon frame in a .ico file or embedded in a PE .exe."""
from __future__ import annotations

import hashlib
import struct
import sys
from io import BytesIO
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


def _sha256_bytes(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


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


def _resource_to_image(data: bytes) -> Image.Image | None:
    if data.startswith(b"\x89PNG\r\n\x1a\n"):
        return Image.open(BytesIO(data)).convert("RGBA")
    return _dib_to_image(data)


def _pe_largest_image(exe: Path) -> Image.Image | None:
    if pefile is None:
        return None
    pe = pefile.PE(str(exe), fast_load=True)
    pe.parse_data_directories(directories=[pefile.DIRECTORY_ENTRY["IMAGE_DIRECTORY_ENTRY_RESOURCE"]])
    images: list[Image.Image] = []
    if not hasattr(pe, "DIRECTORY_ENTRY_RESOURCE"):
        return None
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
                    images.append(img)
    if not images:
        return None
    return max(images, key=lambda im: im.width * im.height)


def icon_file_hash(path: Path) -> str:
    if path.suffix.lower() == ".exe":
        frame = _pe_largest_image(path)
        if frame is None:
            raise ValueError(f"no icon in exe {path}")
        buf = BytesIO()
        frame.save(buf, format="PNG")
        return _sha256_bytes(buf.getvalue())
    frame = _largest_frame(path)
    buf = BytesIO()
    frame.save(buf, format="PNG")
    return _sha256_bytes(buf.getvalue())


def ico_bytes_hash(path: Path) -> str:
    return _sha256_bytes(path.read_bytes())


def main() -> int:
    if len(sys.argv) < 2:
        print("usage: extract_exe_icon_hash.py <file.ico|Spudle.exe> [--raw]", file=sys.stderr)
        return 2
    path = Path(sys.argv[1])
    raw = len(sys.argv) > 2 and sys.argv[2] == "--raw"
    if not path.is_file():
        print(f"missing {path}", file=sys.stderr)
        return 2
    if raw and path.suffix.lower() == ".ico":
        print(ico_bytes_hash(path))
    else:
        print(icon_file_hash(path))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
