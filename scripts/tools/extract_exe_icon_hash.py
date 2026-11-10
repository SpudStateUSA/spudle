#!/usr/bin/env python3
"""Hash a Windows icon and check that an exe has one correctly mapped icon group."""
from __future__ import annotations

import hashlib
import struct
import sys
from dataclasses import dataclass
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


# v5b ships these sizes, in this order, inside the one group Windows should see.
EXPECTED_ICON_SIZES = (16, 24, 32, 48, 256)


class IconGroupError(Exception):
    def __init__(self, errors: list[str]) -> None:
        super().__init__("\n".join(errors))
        self.errors = errors


@dataclass(frozen=True)
class GroupFrame:
    declared: int
    icon_id: int
    width: int
    height: int
    blob: bytes


@dataclass(frozen=True)
class IconGroup:
    label: str
    named: bool
    entry_offset: int
    entry_bytes: bytes
    frames: tuple[GroupFrame, ...]


def _sha256_bytes(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def _is_named(entry: object) -> bool:
    return bool(entry.struct.Name & 0x80000000)  # type: ignore[attr-defined]


def _entry_id(entry: object) -> int | None:
    if _is_named(entry):
        return None
    return int(entry.struct.Id)  # type: ignore[attr-defined]


def _bitmap_size(blob: bytes) -> tuple[int, int]:
    if blob.startswith(b"\x89PNG\r\n\x1a\n") and len(blob) >= 24:
        return struct.unpack(">II", blob[16:24])
    image = _resource_to_image(blob)
    if image is None:
        return (0, 0)
    return (image.width, image.height)


def _first_resource_bytes(pe: object, entry: object) -> bytes | None:
    directory = getattr(entry, "directory", None)
    if directory is None:
        return None
    for lang in directory.entries:
        data = getattr(lang, "data", None)
        if data is None:
            continue
        return pe.get_data(data.struct.OffsetToData, data.struct.Size)  # type: ignore[attr-defined]
    return None


def ico_frame_blobs(data: bytes) -> dict[int, bytes]:
    if len(data) < 6:
        return {}
    count = struct.unpack_from("<HHH", data, 0)[2]
    frames: dict[int, bytes] = {}
    for index in range(count):
        at = 6 + index * 16
        if at + 16 > len(data):
            break
        raw = data[at]
        size = 256 if raw == 0 else raw
        nbytes, offset = struct.unpack_from("<II", data, at + 8)
        frames[size] = data[offset : offset + nbytes]
    return frames


def _load_resource_pe(path: Path) -> object:
    if pefile is None:
        raise IconGroupError(["pefile required: pip install pefile"])
    pe = pefile.PE(str(path), fast_load=True)
    pe.parse_data_directories(directories=[pefile.DIRECTORY_ENTRY["IMAGE_DIRECTORY_ENTRY_RESOURCE"]])
    return pe


def read_icon_groups(path: Path) -> tuple[int, list[IconGroup]]:
    pe = _load_resource_pe(path)
    file_bytes = path.read_bytes()
    icons: dict[int, bytes] = {}
    group_dir = None
    try:
        if not hasattr(pe, "DIRECTORY_ENTRY_RESOURCE"):
            return (0, [])
        for type_entry in pe.DIRECTORY_ENTRY_RESOURCE.entries:
            type_id = _entry_id(type_entry)
            if type_id == 3:
                for id_entry in type_entry.directory.entries:
                    icon_id = _entry_id(id_entry)
                    blob = _first_resource_bytes(pe, id_entry)
                    if icon_id is not None and blob is not None:
                        icons[icon_id] = blob
            elif type_id == 14:
                group_dir = type_entry.directory
        if group_dir is None:
            return (0, [])
        groups: list[IconGroup] = []
        for entry in group_dir.entries:
            named = _is_named(entry)
            if named:
                text = entry.name
                label = 'name:""' if text is None or str(text) == "" else 'name:"%s"' % text
            else:
                label = "id:%s" % _entry_id(entry)
            entry_offset = entry.struct.get_file_offset()
            entry_bytes = bytes(file_bytes[entry_offset : entry_offset + 8])
            frames: list[GroupFrame] = []
            blob = _first_resource_bytes(pe, entry)
            if blob is not None and len(blob) >= 6:
                count = struct.unpack_from("<HHH", blob, 0)[2]
                for index in range(count):
                    at = 6 + index * 14
                    if at + 14 > len(blob):
                        break
                    declared = 256 if blob[at] == 0 else blob[at]
                    declared_h = 256 if blob[at + 1] == 0 else blob[at + 1]
                    icon_id = struct.unpack_from("<H", blob, at + 12)[0]
                    icon_blob = icons.get(icon_id, b"")
                    width, height = _bitmap_size(icon_blob)
                    if declared_h != declared:
                        width = -1
                    frames.append(GroupFrame(declared, icon_id, width, height, icon_blob))
            groups.append(IconGroup(label, named, entry_offset, entry_bytes, tuple(frames)))
        return (group_dir.struct.get_file_offset(), groups)
    finally:
        pe.close()


def frame_mismatches(group: IconGroup, ico_frames: dict[int, bytes]) -> list[str]:
    errors: list[str] = []
    declared: list[int] = []
    hashes = {size: _sha256_bytes(blob) for size, blob in ico_frames.items()}
    for frame in group.frames:
        if frame.declared in declared:
            errors.append("group %s declares %d more than once" % (group.label, frame.declared))
        declared.append(frame.declared)
        if frame.width != frame.declared or frame.height != frame.declared:
            errors.append(
                "group %s declares %d but the bitmap is %dx%d"
                % (group.label, frame.declared, frame.width, frame.height)
            )
        want = hashes.get(frame.declared)
        got = _sha256_bytes(frame.blob)
        if want is None or got != want:
            errors.append("group %s size %d hash does not match the v5b frame" % (group.label, frame.declared))
    if set(declared) != set(EXPECTED_ICON_SIZES) or len(declared) != len(EXPECTED_ICON_SIZES):
        errors.append("group %s sizes %s are not %s" % (group.label, declared, list(EXPECTED_ICON_SIZES)))
    return errors


def audit_icon_groups(groups: list[IconGroup], ico_frames: dict[int, bytes]) -> list[str]:
    errors: list[str] = []
    if set(ico_frames) != set(EXPECTED_ICON_SIZES) or len(ico_frames) != len(EXPECTED_ICON_SIZES):
        errors.append("v5b ico frames are %s not %s" % (sorted(ico_frames), list(EXPECTED_ICON_SIZES)))
    if len(groups) != 1:
        errors.append("expected one icon group, found %d" % len(groups))
    for group in groups:
        errors.extend(frame_mismatches(group, ico_frames))
    return errors


def check_icon_groups(exe: Path, ico: Path) -> list[str]:
    _dir_off, groups = read_icon_groups(exe)
    return audit_icon_groups(groups, ico_frame_blobs(ico.read_bytes()))


def _rewrite_group_directory(path: Path, dir_off: int, groups: list[IconGroup], keeper: IconGroup) -> None:
    data = bytearray(path.read_bytes())
    named = 1 if keeper.named else 0
    ident = 0 if keeper.named else 1
    data[dir_off + 12 : dir_off + 14] = struct.pack("<H", named)
    data[dir_off + 14 : dir_off + 16] = struct.pack("<H", ident)
    slot0 = dir_off + 16
    if len(keeper.entry_bytes) != 8:
        raise IconGroupError(["icon group entry is %d bytes" % len(keeper.entry_bytes)])
    data[slot0 : slot0 + 8] = keeper.entry_bytes
    for index in range(1, len(groups)):
        at = slot0 + index * 8
        data[at : at + 8] = b"\x00" * 8
    path.write_bytes(data)


def _refresh_pe_checksum(path: Path) -> None:
    pe = pefile.PE(str(path))
    try:
        checksum = pe.generate_checksum() & 0xFFFFFFFF
        offset = pe.OPTIONAL_HEADER.get_field_absolute_offset("CheckSum")
    finally:
        pe.close()
    with path.open("r+b") as handle:
        handle.seek(offset)
        handle.write(struct.pack("<I", checksum))


def keep_one_icon_group(exe: Path, ico: Path) -> str:
    ico_frames = ico_frame_blobs(ico.read_bytes())
    dir_off, groups = read_icon_groups(exe)
    good = [group for group in groups if not frame_mismatches(group, ico_frames)]
    if len(good) != 1:
        detail = []
        for group in groups:
            bad = frame_mismatches(group, ico_frames)
            detail.append("%s: %s" % (group.label, "ok" if not bad else "; ".join(bad)))
        raise IconGroupError(
            ["need exactly one correct icon group, found %d of %d" % (len(good), len(groups)), *detail]
        )
    if len(groups) == 1:
        return "already one icon group"
    _rewrite_group_directory(exe, dir_off, groups, good[0])
    _refresh_pe_checksum(exe)
    return "kept one icon group"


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


def ico_frame_sizes(path: Path) -> list[int]:
    data = path.read_bytes()
    if len(data) < 6:
        return []
    count = struct.unpack_from("<HHH", data, 0)[2]
    sizes: list[int] = []
    for i in range(count):
        at = 6 + i * 16
        if at >= len(data):
            break
        raw = data[at]
        sizes.append(256 if raw == 0 else raw)
    return sizes


def _pe_group_sizes(exe: Path) -> list[int]:
    if pefile is None:
        return []
    pe = pefile.PE(str(exe), fast_load=True)
    pe.parse_data_directories(directories=[pefile.DIRECTORY_ENTRY["IMAGE_DIRECTORY_ENTRY_RESOURCE"]])
    if not hasattr(pe, "DIRECTORY_ENTRY_RESOURCE"):
        return []
    sizes: list[int] = []
    for type_entry in pe.DIRECTORY_ENTRY_RESOURCE.entries:
        # RT_GROUP_ICON
        if type_entry.struct.Id != 14:
            continue
        for id_entry in type_entry.directory.entries:
            for res_entry in id_entry.directory.entries:
                offset = res_entry.data.struct.OffsetToData
                size = res_entry.data.struct.Size
                data = pe.get_data(offset, size)
                if len(data) < 6:
                    continue
                count = struct.unpack_from("<HHH", data, 0)[2]
                for i in range(count):
                    at = 6 + i * 14
                    if at >= len(data):
                        break
                    raw = data[at]
                    sizes.append(256 if raw == 0 else raw)
    return sizes


def icon_frame_sizes(path: Path) -> list[int]:
    if path.suffix.lower() == ".exe":
        return _pe_group_sizes(path)
    return ico_frame_sizes(path)


def main() -> int:
    if len(sys.argv) < 2:
        print(
            "usage: extract_exe_icon_hash.py <file.ico|Spudle.exe> [--raw|--has-size N|--check-groups ICO|--keep-one-group ICO]",
            file=sys.stderr,
        )
        return 2
    path = Path(sys.argv[1])
    if not path.is_file():
        print(f"missing {path}", file=sys.stderr)
        return 2
    if len(sys.argv) > 3 and sys.argv[2] == "--has-size":
        want = int(sys.argv[3])
        sizes = icon_frame_sizes(path)
        if want not in sizes:
            print(f"missing {want}px frame in {path}: {sizes}", file=sys.stderr)
            return 1
        print(want)
        return 0
    if len(sys.argv) > 2 and sys.argv[2] in ("--check-groups", "--keep-one-group"):
        if len(sys.argv) < 4:
            print("need the v5b ico path", file=sys.stderr)
            return 2
        ico = Path(sys.argv[3])
        if not ico.is_file():
            print(f"missing {ico}", file=sys.stderr)
            return 2
        try:
            if sys.argv[2] == "--keep-one-group":
                print(keep_one_icon_group(path, ico))
            else:
                errors = check_icon_groups(path, ico)
                if errors:
                    print("\n".join(errors), file=sys.stderr)
                    return 1
                print("one icon group: " + " ".join(str(size) for size in EXPECTED_ICON_SIZES))
        except IconGroupError as exc:
            print(exc, file=sys.stderr)
            return 1
        return 0
    raw = len(sys.argv) > 2 and sys.argv[2] == "--raw"
    if raw and path.suffix.lower() == ".ico":
        print(ico_bytes_hash(path))
    else:
        print(icon_file_hash(path))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
