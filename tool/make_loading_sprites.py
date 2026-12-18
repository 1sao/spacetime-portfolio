"""Writes the loading notice's pixel art: web/loading/hole.png, a strip of
frames of a small black hole whose disk turns, and web/loading/word.png, the
word LOADING in the letters of PixelText. One image pixel is one art pixel;
the page grows them with `image-rendering: pixelated`.

Run from the repository's root: python3 tool/make_loading_sprites.py
"""

import math
import struct
import zlib
from pathlib import Path

# The disk's ramp, from shadow to light, as in hole_layer_ramps.dart.
DISK = [0x1A0A10, 0x3A1218, 0x74211F, 0xC4472B, 0xF2913D, 0xFFD27A, 0xFFF6DC]
HOLE = 0x05060A
WORD = 0xA99D84  # SiteColors.dialGray
WORD_SHADOW = 0x150B1C  # PixelText's shadow

FRAMES = 16
WIDTH, HEIGHT = 29, 17
CENTER_X, CENTER_Y = 14, 9
DISK_RADIUS_X, DISK_RADIUS_Y = 13.5, 3.4
DISK_INNER = 0.38  # Of the outer radius.
HOLE_RADIUS = 4.4
ARC_WIDTH = 1.4  # The back of the disk, bent over the hole.

GLYPHS = {
    'L': [0x10, 0x10, 0x10, 0x10, 0x10, 0x10, 0x1F],
    'O': [0x0E, 0x11, 0x11, 0x11, 0x11, 0x11, 0x0E],
    'A': [0x0E, 0x11, 0x11, 0x1F, 0x11, 0x11, 0x11],
    'D': [0x1E, 0x11, 0x11, 0x11, 0x11, 0x11, 0x1E],
    'I': [0x1F, 0x04, 0x04, 0x04, 0x04, 0x04, 0x1F],
    'N': [0x11, 0x19, 0x19, 0x15, 0x13, 0x13, 0x11],
    'G': [0x0E, 0x11, 0x10, 0x17, 0x11, 0x11, 0x0E],
}


def png(path, width, height, rows):
    """rows: lists of 0xRRGGBB or None (transparent)."""
    raw = b''.join(
        b'\0' + b''.join(
            b'\0\0\0\0' if c is None else struct.pack('>I', c << 8 | 0xFF)
            for c in row)
        for row in rows)

    def chunk(kind, data):
        return (struct.pack('>I', len(data)) + kind + data +
                struct.pack('>I', zlib.crc32(kind + data)))

    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(
        b'\x89PNG\r\n\x1a\n' +
        chunk(b'IHDR', struct.pack('>IIBBBBB', width, height, 8, 6, 0, 0, 0)) +
        chunk(b'IDAT', zlib.compress(raw, 9)) + chunk(b'IEND', b''))


def disk_level(radius, angle, spot):
    """The disk's ramp index at a point: hotter inside, brighter on the side
    that comes toward the viewer, and brightest at the turning hot spot."""
    level = 4 - 3 * (radius - DISK_INNER) / (1 - DISK_INNER)
    if math.cos(angle) < 0:
        level += 1
    gap = abs((angle - spot + math.pi) % (2 * math.pi) - math.pi)
    level += 2 if gap < 0.35 else 1 if gap < 0.75 else 0
    return DISK[max(0, min(len(DISK) - 1, round(level)))]


def hole_frame(index):
    spot = -2 * math.pi * index / FRAMES
    rows = []
    for y in range(HEIGHT):
        row = []
        for x in range(WIDTH):
            dx, dy = x - CENTER_X, y - CENTER_Y
            u, v = dx / DISK_RADIUS_X, dy / DISK_RADIUS_Y
            radius = math.hypot(u, v)
            angle = math.atan2(v, u)
            from_hole = math.hypot(dx, dy)
            color = None
            in_disk = DISK_INNER <= radius <= 1
            if in_disk and dy < 0:
                color = disk_level(radius, angle, spot)
            if HOLE_RADIUS < from_hole <= HOLE_RADIUS + ARC_WIDTH:
                arc_angle = math.atan2(-dy, dx)
                color = disk_level(DISK_INNER + 0.1, math.pi - arc_angle, spot)
            if from_hole <= HOLE_RADIUS:
                color = HOLE
            if in_disk and dy >= 0:
                color = disk_level(radius, angle, spot)
            row.append(color)
        rows.append(row)
    return rows


def word(text):
    width = len(text) * 6 - 1 + 1
    rows = [[None] * width for _ in range(8)]
    for shadow, color in ((1, WORD_SHADOW), (0, WORD)):
        for index, letter in enumerate(text):
            for y, bits in enumerate(GLYPHS[letter]):
                for x in range(5):
                    if bits >> (4 - x) & 1:
                        rows[y + shadow][index * 6 + x + shadow] = color
    return width, rows


frames = [hole_frame(i) for i in range(FRAMES)]
png(Path('web/loading/hole.png'), WIDTH * FRAMES, HEIGHT,
    [sum((frame[y] for frame in frames), []) for y in range(HEIGHT)])
word_width, word_rows = word('LOADING')
png(Path('web/loading/word.png'), word_width, 8, word_rows)
