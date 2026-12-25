"""Check the required PNGs from a clean Godot review run without image libraries."""
from pathlib import Path
import sys
import zlib

SCENES = dict(bamboo="camp", mountain="gate", marsh="altar", valley="stele",
              dock="river", temple="court", firefly="pond")
REQUIRED = [f"{preset}/{view}.png" for preset in ("high", "phone")
            for view in ("plaza", "hero", "gate", "ui_hud", "ui_fight", "ui_menu")]
REQUIRED.extend(f"high/{view}.png" for view in ("face", "portrait", "market", "ui_fx", "ui_dlg",
                                                   "ui_windup", "ui_contact", "ui_recovery"))
REQUIRED.extend(f"areas/{area}/{view}.png" for area, view in SCENES.items())


def verify(path):
    data = path.read_bytes()
    if not data.startswith(b"\x89PNG\r\n\x1a\n"):
        raise ValueError("invalid PNG signature")
    offset = 8
    image_data = bytearray()
    dimensions = None
    while offset + 12 <= len(data):
        length = int.from_bytes(data[offset:offset + 4], "big")
        end = offset + 8 + length
        chunk = data[offset + 4:end]
        if end + 4 > len(data) or zlib.crc32(chunk) != int.from_bytes(data[end:end + 4], "big"):
            raise ValueError("truncated or corrupt PNG chunk")
        if chunk[:4] == b"IHDR":
            dimensions = (int.from_bytes(chunk[4:8], "big"), int.from_bytes(chunk[8:12], "big"))
        elif chunk[:4] == b"IDAT":
            image_data.extend(chunk[4:])
        elif chunk[:4] == b"IEND":
            if not dimensions or min(dimensions) < 320 or not image_data:
                raise ValueError("missing image or invalid dimensions")
            raw = zlib.decompress(image_data)
            if len(raw) < dimensions[0] * dimensions[1]:
                raise ValueError("missing pixel rows")
            # A clear-only frame is still a valid PNG. The game always renders
            # complex scenery or a textured interface, even on the low preset.
            if len(image_data) < dimensions[0] * dimensions[1] // 32:
                raise ValueError("empty or nearly uniform render")
            return dimensions
        offset = end + 4
    raise ValueError("incomplete PNG")


if __name__ == "__main__":
    root = Path(sys.argv[1])
    errors = []
    frames = {}
    sizes = {}
    for filename in REQUIRED:
        try:
            path = root / filename
            size = verify(path)
            preset = filename.split("/")[0]
            if sizes.setdefault(preset, size) != size:
                raise ValueError("unexpected viewport change")
            frame = zlib.crc32(path.read_bytes())
            if frame in frames:
                raise ValueError(f"repeated frame from {frames[frame]}")
            frames[frame] = filename
        except (ValueError, OSError, zlib.error) as err:
            errors.append(f"{filename} - {err}")
    if errors:
        sys.exit("\n".join(errors))
    print(f"Verified {len(REQUIRED)} required captures")
