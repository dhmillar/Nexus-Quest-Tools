"""Rasterize the designed refresh glyph to the WoW addon's alpha-only TGA."""
import math
from pathlib import Path
import struct
import sys

SIZE, SAMPLES = 32, 8
CENTER, RADIUS, THICKNESS = 16, 10.3, 3.2
END, TIP, GAP = 315, 347, 54
START = (TIP + GAP) % 360
THETA = math.radians(END)
OUT = (math.cos(THETA), math.sin(THETA))
FORWARD = (-OUT[1], OUT[0])
BASE = tuple(CENTER + RADIUS * v for v in OUT)
REACH = RADIUS * math.tan(math.radians(TIP - END))
HEAD = (
    tuple(a - 5 * b for a, b in zip(BASE, OUT)),
    tuple(a + 5 * b for a, b in zip(BASE, OUT)),
    tuple(a + REACH * b for a, b in zip(BASE, FORWARD)),
)


def contains(x, y):
    dx, dy = x - CENTER, y - CENTER
    angle = math.degrees(math.atan2(dy, dx)) % 360
    if abs(math.hypot(dx, dy) - RADIUS) <= THICKNESS / 2 and START <= angle <= END:
        return True
    # A flat tail keeps the entire prescribed gap open.
    edges = [(b[0] - a[0]) * (y - a[1]) - (b[1] - a[1]) * (x - a[0])
             for a, b in zip(HEAD, HEAD[1:] + HEAD[:1])]
    return min(edges) >= 0 or max(edges) <= 0


def render():
    assert ((START - TIP) % 360) / 360 == .15
    assert all(not contains(CENTER + r * math.cos(math.radians(angle)),
                            CENTER + r * math.sin(math.radians(angle)))
               for angle in range(TIP + 2, TIP + GAP)
               for r in (RADIUS - 1, RADIUS, RADIUS + 1))
    header = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, SIZE, SIZE, 32, 0x28)
    out = bytearray(header)
    for y in range(SIZE):
        for x in range(SIZE):
            cover = sum(contains(x + (u + .5) / SAMPLES, y + (v + .5) / SAMPLES)
                        for v in range(SAMPLES) for u in range(SAMPLES))
            out.extend((255, 255, 255, round(255 * cover / SAMPLES ** 2)))
    return out


if __name__ == "__main__":
    target = Path(__file__).resolve().parents[1] / "NQT" / "ResumeAuto.tga"
    designed = render()
    if "--check" in sys.argv:
        assert target.read_bytes() == designed, "Refresh asset does not match the design"
    else:
        target.write_bytes(designed)

