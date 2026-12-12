# Modified for FalseLight. See NOTICE for upstream attribution.
"""Generate the FalseLight icon assets using only the Python standard library."""
from pathlib import Path
import struct
import zlib

SIZES = (16, 24, 32, 48, 64, 128, 256)
BACKGROUND = (14, 20, 37, 255)
LIGHT = (109, 242, 218, 255)
ACCENT = (163, 167, 255, 255)
CLEAR = (0, 0, 0, 0)


def sample(x, y):
    # Rounded square with a split beam in the shape of an F.
    dx = max(0.18 - x, 0, x - 0.82)
    dy = max(0.18 - y, 0, y - 0.82)
    if dx * dx + dy * dy > 0.18 ** 2:
        return CLEAR
    if 0.25 <= x <= 0.38 and 0.23 <= y <= 0.77:
        return LIGHT
    if 0.38 <= x <= 0.79 and 0.23 <= y <= 0.36:
        return LIGHT
    if 0.38 <= x <= 0.66 and 0.45 <= y <= 0.58:
        return ACCENT
    return BACKGROUND


def chunk(kind, data):
    return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))


def png(size):
    pixels = bytearray()
    for y in range(size):
        pixels.append(0)
        for x in range(size):
            colors = [sample((x + sx) / size, (y + sy) / size)
                      for sy in (0.25, 0.75) for sx in (0.25, 0.75)]
            opaque = [color for color in colors if color[3]]
            if opaque:
                pixels.extend(sum(color[i] for color in opaque) // len(opaque) for i in range(3))
                pixels.append(255 * len(opaque) // len(colors))
            else:
                pixels.extend(CLEAR)
    header = struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0)
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header) + chunk(b"IDAT", zlib.compress(pixels)) + chunk(b"IEND", b"")


def main():
    directory = Path(__file__).resolve().parents[1] / "assets" / "icon"
    images = [(size, png(size)) for size in SIZES]
    directory_entries = bytearray()
    offset = 6 + 16 * len(images)
    for size, image in images:
        directory_entries.extend(struct.pack("<BBBBHHII", size % 256, size % 256, 0, 0, 1, 32, len(image), offset))
        offset += len(image)
        if size in (16, 32, 256):
            (directory / f"falselight_{size}.png").write_bytes(image)
    (directory / "falselight.ico").write_bytes(
        struct.pack("<HHH", 0, 1, len(images)) + directory_entries + b"".join(image for _, image in images)
    )


if __name__ == "__main__":
    main()
