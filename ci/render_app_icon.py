"""Draw the Pomodoro icon: a minimalist glowing tomato-red focus ring with a crisp timer hand and sage leaf accent on deep obsidian."""
import math
import struct
import zlib
from pathlib import Path


def chunk(tag, data):
    return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)


def png(width, height, rows):
    raw = bytearray()
    for row in rows:
        raw.append(0)
        raw.extend(row)
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)) + chunk(
        b"IDAT", zlib.compress(bytes(raw), 9)
    ) + chunk(b"IEND", b"")


def render(size):
    cx = size / 2.0
    cy = size * 0.54
    outer_r = size * 0.33
    inner_r = size * 0.255
    rows = []

    for y in range(size):
        row = bytearray()
        dy = y - cy
        for x in range(size):
            dx = x - cx
            dist = math.hypot(dx, dy)

            # Deep obsidian background with subtle warm radial glow
            bg_glow = max(0.0, 1.0 - dist / (size * 0.65))
            r = int(11 + 14 * bg_glow)
            g = int(12 + 8 * bg_glow)
            b = int(15 + 10 * bg_glow)

            # Circular focus ring
            if inner_r <= dist <= outer_r:
                # Angle from top (12 o'clock) clockwise in [0, 1)
                angle = (math.atan2(dx, -dy) / (2.0 * math.pi)) % 1.0
                if angle <= 0.78:
                    # Active tomato-coral gradient along the arc
                    t = angle / 0.78
                    r = int(255 - 15 * t)
                    g = int(92 - 28 * t)
                    b = int(68 - 20 * t)
                else:
                    # Subtle dark track for the remaining 22%
                    r, g, b = 38, 40, 48

            # Crisp center pivot dot
            if dist <= size * 0.032:
                r, g, b = 244, 245, 248

            # Minimalist minute hand pointing toward ~10 o'clock
            # Line segment from (cx, cy) to (cx - 0.13*size, cy - 0.14*size)
            hx, hy = -size * 0.125, -size * 0.135
            hlen2 = hx * hx + hy * hy
            proj = max(0.0, min(1.0, (dx * hx + dy * hy) / hlen2))
            px = dx - proj * hx
            py = dy - proj * hy
            if math.hypot(px, py) <= size * 0.018:
                r, g, b = 244, 245, 248

            # Minimalist sage-green tomato crown / leaf at 12 o'clock above the ring
            lx = dx
            ly = y - (cy - outer_r - size * 0.055)
            # Tilted capsule crown
            if abs(lx) <= size * 0.085 and abs(ly + 0.25 * abs(lx)) <= size * 0.022:
                r, g, b = 78, 205, 132

            row.extend((max(0, min(255, r)), max(0, min(255, g)), max(0, min(255, b))))
        rows.append(bytes(row))
    return rows


def main():
    destination = Path(__file__).resolve().parents[1] / "Pomodoro" / "Assets.xcassets" / "AppIcon.appiconset" / "AppIcon.png"
    destination.write_bytes(png(1024, 1024, render(1024)))
    print(f"Wrote {destination.name} ({destination.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
