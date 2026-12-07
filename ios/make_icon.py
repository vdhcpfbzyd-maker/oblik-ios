#!/usr/bin/env python3
"""Draw the ОБЛИК app icon with the stdlib only."""
import struct
import sys
import zlib


def chunk(tag: bytes, data: bytes) -> bytes:
    return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)


def inside(x: int, y: int, left: int, top: int, size: int, radius: int) -> bool:
    right = left + size
    bottom = top + size
    if x < left or y < top or x >= right or y >= bottom:
        return False
    cx = min(max(x, left + radius), right - radius - 1)
    cy = min(max(y, top + radius), bottom - radius - 1)
    dx = x - cx
    dy = y - cy
    return dx * dx + dy * dy <= radius * radius


def main() -> None:
    out = sys.argv[1] if len(sys.argv) > 1 else "AppIcon.png"
    w = h = 1024
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        for x in range(w):
            if inside(x, y, 430, 390, 470, 110):
                raw.extend((255, 90, 54))
            elif inside(x, y, 150, 170, 520, 128):
                raw.extend((244, 241, 234))
            else:
                raw.extend((9, 9, 11))
    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(bytes(raw), 9))
    png += chunk(b"IEND", b"")
    with open(out, "wb") as f:
        f.write(png)


if __name__ == "__main__":
    main()
