"""Generate the tintable 2x refresh mask in bottom-up BGRA TGA format."""
import math
from pathlib import Path
import struct

size, samples = 32, 8
radius, stroke = 5.35, 0.9
start, end = map(math.radians, (-165, -38))
sx, sy = radius * math.cos(start), radius * math.sin(start)
c, s = math.cos(end), math.sin(end)


def inside(x, y):
    # Opposing arrows share a silhouette after half a turn.
    if y > 0:
        x, y = -x, -y
    if start <= math.atan2(y, x) <= end and abs(math.hypot(x, y) - radius) <= stroke:
        return True
    if math.hypot(x - sx, y - sy) <= stroke:
        return True
    along, across = -x * s + y * c, x * c + y * s - radius
    return -0.65 <= along <= 2.6 and abs(across) <= (2.6 - along) * 0.66


data = bytearray(struct.pack("<BBB5xHHHHBB", 0, 0, 2, 0, 0, size, size, 32, 8))
for j in reversed(range(size)):
    for i in range(size):
        hits = sum(inside((i + (u + .5) / samples) / 2 - 8,
                          (j + (v + .5) / samples) / 2 - 8)
                   for u in range(samples) for v in range(samples))
        data.extend((255, 255, 255, round(255 * hits / samples**2)))
(Path(__file__).resolve().parents[1] / "Refresh.tga").write_bytes(data)
