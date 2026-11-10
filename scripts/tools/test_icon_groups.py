#!/usr/bin/env python3
"""A stale icon group fails the per-group check. Repairing it leaves one group that passes."""
from __future__ import annotations

import struct
import sys
import tempfile
from io import BytesIO
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import extract_exe_icon_hash as icon  # noqa: E402


def _png(size: int, color: tuple[int, int, int, int]) -> bytes:
    image = Image.new("RGBA", (size, size), color)
    buf = BytesIO()
    image.save(buf, format="PNG")
    return buf.getvalue()


def _write_ico(path: Path, frames: dict[int, bytes]) -> None:
    sizes = list(icon.EXPECTED_ICON_SIZES)
    header = struct.pack("<HHH", 0, 1, len(sizes))
    offset = 6 + 16 * len(sizes)
    entries = b""
    body = b""
    for size in sizes:
        blob = frames[size]
        raw = 0 if size >= 256 else size
        entries += struct.pack("<BBBBHHII", raw, raw, 0, 0, 1, 32, len(blob), offset)
        body += blob
        offset += len(blob)
    path.write_bytes(header + entries + body)


def _grp(rows: list[tuple[int, int, int]]) -> bytes:
    blob = struct.pack("<HHH", 0, 1, len(rows))
    for size, nbytes, icon_id in rows:
        raw = 0 if size >= 256 else size
        blob += struct.pack("<BBBBHHIH", raw, raw, 0, 0, 1, 32, nbytes, icon_id)
    return blob


class _Rsrc:
    def __init__(self) -> None:
        self.base = 0x1000
        self.buf = bytearray(32)

    def add(self, data: bytes) -> int:
        while len(self.buf) % 4:
            self.buf.append(0)
        off = len(self.buf)
        self.buf += data
        return off

    def data_entry(self, data_off: int, size: int) -> int:
        return self.add(struct.pack("<IIII", self.base + data_off, size, 0, 0))

    def directory(self, entries: list[tuple[int, bool, int, bool]]) -> int:
        while len(self.buf) % 4:
            self.buf.append(0)
        off = len(self.buf)
        named = sum(1 for _ident, is_named, _child, _is_dir in entries if is_named)
        self.buf += struct.pack("<IIHHHH", 0, 0, 0, 0, named, len(entries) - named)
        for ident, is_named, child, is_dir in entries:
            name = (0x80000000 | ident) if is_named else ident
            point = (0x80000000 | child) if is_dir else child
            self.buf += struct.pack("<II", name, point)
        return off

    def write_root(self, icon_dir: int, group_dir: int) -> None:
        struct.pack_into("<IIHHHH", self.buf, 0, 0, 0, 0, 0, 0, 2)
        struct.pack_into("<II", self.buf, 16, 3, 0x80000000 | icon_dir)
        struct.pack_into("<II", self.buf, 24, 14, 0x80000000 | group_dir)


def _pe(resource: bytes) -> bytes:
    file_align = 0x200
    sect_align = 0x1000
    e_lfanew = 0x80
    size_opt = 0xE0
    sect_off = e_lfanew + 4 + 20 + size_opt
    raw_ptr = 0x200
    raw_size = (len(resource) + file_align - 1) & ~(file_align - 1)
    size_image = sect_align + ((len(resource) + sect_align - 1) & ~(sect_align - 1))
    blob = bytearray(raw_ptr + raw_size)
    blob[0:2] = b"MZ"
    struct.pack_into("<I", blob, 0x3C, e_lfanew)
    blob[e_lfanew : e_lfanew + 4] = b"PE\0\0"
    struct.pack_into("<HHIIIHH", blob, e_lfanew + 4, 0x14C, 1, 0, 0, 0, size_opt, 0x102)
    opt = e_lfanew + 24
    struct.pack_into("<H", blob, opt, 0x10B)
    struct.pack_into("<I", blob, opt + 28, 0x400000)
    struct.pack_into("<I", blob, opt + 32, sect_align)
    struct.pack_into("<I", blob, opt + 36, file_align)
    struct.pack_into("<H", blob, opt + 48, 6)
    struct.pack_into("<I", blob, opt + 56, size_image)
    struct.pack_into("<I", blob, opt + 60, raw_ptr)
    struct.pack_into("<H", blob, opt + 68, 3)
    struct.pack_into("<I", blob, opt + 92, 16)
    struct.pack_into("<II", blob, opt + 96 + 16, 0x1000, len(resource))
    blob[sect_off : sect_off + 8] = b".rsrc\0\0\0"
    struct.pack_into(
        "<IIIIIIHHI",
        blob,
        sect_off + 8,
        len(resource),
        0x1000,
        raw_size,
        raw_ptr,
        0,
        0,
        0,
        0,
        0x40000040,
    )
    blob[raw_ptr : raw_ptr + len(resource)] = resource
    return bytes(blob)


def _build_exe(path: Path, pngs: dict[int, bytes], stale: bool) -> None:
    sizes = list(icon.EXPECTED_ICON_SIZES)
    rs = _Rsrc()
    png_at = {size: rs.add(pngs[size]) for size in sizes}
    good_rows = [(size, len(pngs[size]), index + 1) for index, size in enumerate(sizes)]
    # The leftover group still says 32, 48, and 256, but those ids are the 24, 32, and 48 bitmaps.
    stale_rows = [
        (16, len(pngs[16]), 1),
        (32, len(pngs[24]), 2),
        (48, len(pngs[32]), 3),
        (256, len(pngs[48]), 4),
    ]
    good_at = rs.add(_grp(good_rows))
    stale_at = rs.add(_grp(stale_rows)) if stale else 0
    name_at = rs.add(struct.pack("<H", 0))
    png_data = {size: rs.data_entry(png_at[size], len(pngs[size])) for size in sizes}
    good_data = rs.data_entry(good_at, len(_grp(good_rows)))
    stale_data = rs.data_entry(stale_at, len(_grp(stale_rows))) if stale else 0
    png_lang = {size: rs.directory([(0x409, False, png_data[size], False)]) for size in sizes}
    good_lang = rs.directory([(0x409, False, good_data, False)])
    stale_lang = rs.directory([(0x409, False, stale_data, False)]) if stale else 0
    icon_dir = rs.directory([(index + 1, False, png_lang[size], True) for index, size in enumerate(sizes)])
    if stale:
        group_dir = rs.directory(
            [
                (name_at, True, stale_lang, True),
                (0, False, good_lang, True),
            ]
        )
    else:
        group_dir = rs.directory([(0, False, good_lang, True)])
    rs.write_root(icon_dir, group_dir)
    path.write_bytes(_pe(bytes(rs.buf)))


def _checksum_matches(path: Path) -> bool:
    import pefile

    pe = pefile.PE(str(path))
    try:
        return pe.generate_checksum() == pe.OPTIONAL_HEADER.CheckSum
    finally:
        pe.close()


def main() -> int:
    pngs = {
        16: _png(16, (16, 1, 1, 255)),
        24: _png(24, (24, 2, 2, 255)),
        32: _png(32, (32, 3, 3, 255)),
        48: _png(48, (48, 4, 4, 255)),
        256: _png(256, (255, 5, 5, 255)),
    }
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        ico = root / "app.ico"
        _write_ico(ico, pngs)
        stale = root / "stale.exe"
        _build_exe(stale, pngs, stale=True)
        _dir, groups = icon.read_icon_groups(stale)
        declared = [frame.declared for group in groups for frame in group.frames]
        assert set(declared) == set(icon.EXPECTED_ICON_SIZES), declared
        errors = icon.check_icon_groups(stale, ico)
        assert errors, "stale exe should fail the group check"
        assert any("expected one icon group, found 2" in line for line in errors), errors
        assert any("declares 32 but the bitmap is 24x24" in line for line in errors), errors
        assert any("declares 48 but the bitmap is 32x32" in line for line in errors), errors
        assert any("declares 256 but the bitmap is 48x48" in line for line in errors), errors
        print("FAIL stale icon group")
        for line in errors:
            print(" ", line)
        status = icon.keep_one_icon_group(stale, ico)
        assert status == "kept one icon group", status
        assert icon.check_icon_groups(stale, ico) == [], icon.check_icon_groups(stale, ico)
        assert _checksum_matches(stale)
        _dir, repaired = icon.read_icon_groups(stale)
        assert len(repaired) == 1, repaired
        assert [frame.declared for frame in repaired[0].frames] == list(icon.EXPECTED_ICON_SIZES)
        print("PASS one repaired icon group")
        good = root / "good.exe"
        _build_exe(good, pngs, stale=False)
        assert icon.check_icon_groups(good, ico) == []
        assert icon.keep_one_icon_group(good, ico) == "already one icon group"
        print("PASS already one icon group")
    print("OK icon groups fail then pass")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except AssertionError as exc:
        print("FAIL %s" % exc, file=sys.stderr)
        raise SystemExit(1)
