"""Draws the enemy sprite sheets in sprite/enemies/. Run from the project root: python tools/make_enemy_art.py"""
import math, pathlib, struct, sys, zlib

OUTLINE = (9, 8, 14, 255)
# Each material is (shadow, base, light).
SOOT = ((20, 16, 30), (38, 30, 52), (72, 58, 94))
EMBER = ((196, 84, 34), (255, 150, 58), (255, 226, 150))
WING = ((44, 30, 62), (76, 52, 98), (126, 94, 148))
FUZZ = ((120, 104, 96), (176, 160, 142), (226, 214, 190))
BRASS = ((92, 66, 34), (156, 118, 56), (222, 184, 100))
CLOTH = ((18, 42, 50), (32, 70, 78), (58, 112, 114))
IRON = ((34, 44, 54), (68, 86, 98), (128, 150, 160))
SKIN = ((40, 74, 76), (70, 118, 112), (118, 168, 150))
SHELL = ((84, 26, 34), (146, 48, 46), (212, 92, 66))
BELLY = ((138, 88, 66), (196, 140, 100), (236, 192, 140))
WOOD = ((54, 32, 22), (100, 62, 38), (148, 100, 60))
GOLD = ((168, 110, 30), (238, 184, 60), (255, 236, 150))
WEED = ((24, 60, 38), (44, 102, 58), (86, 156, 84))


class Canvas:
    def __init__(self, width, height):
        self.w, self.h = width, height
        self.px = {}

    def paint(self, cells, material, outline=True, shade=True):
        cells = {(x, y) for x, y in cells if 0 <= x < self.w and 0 <= y < self.h}
        if outline:
            for x, y in cells:
                for n in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if n not in cells and 0 <= n[0] < self.w and 0 <= n[1] < self.h:
                        self.px[n] = OUTLINE
        for x, y in cells:
            tone = 1
            if shade:
                # Light comes from the upper left, as on the hero.
                if (x, y - 1) not in cells or (x - 1, y - 1) not in cells:
                    tone = 2
                elif (x, y + 2) not in cells or (x + 2, y + 1) not in cells:
                    tone = 0
            self.px[(x, y)] = material[tone] + (255,)

    def dot(self, x, y, colour):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[(round(x), round(y))] = colour + (255,)


def ellipse(cx, cy, rx, ry):
    return {(x, y) for x in range(int(cx - rx) - 1, int(cx + rx) + 2) for y in range(int(cy - ry) - 1, int(cy + ry) + 2)
            if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1.0}


def poly(*points):
    xs, ys = [p[0] for p in points], [p[1] for p in points]
    cells = set()
    for x in range(int(min(xs)), int(max(xs)) + 1):
        for y in range(int(min(ys)), int(max(ys)) + 1):
            inside = False
            for i, (ax, ay) in enumerate(points):
                bx, by = points[i - 1]
                if (ay > y) != (by > y) and x < (bx - ax) * (y - ay) / (by - ay) + ax:
                    inside = not inside
            if inside:
                cells.add((x, y))
    return cells


def line(x0, y0, x1, y1, width=1):
    cells = set()
    steps = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
    for i in range(steps + 1):
        x, y = x0 + (x1 - x0) * i / steps, y0 + (y1 - y0) * i / steps
        r = (width - 1) / 2
        for dx in range(width):
            for dy in range(width):
                cells.add((round(x - r + dx), round(y - r + dy)))
    return cells


def eye(c, x, y, big=False):
    for dx, dy in ((0, 0), (1, 0), (0, 1), (1, 1)) + (((0, 2), (1, 2), (-1, 1), (2, 1)) if big else ()):
        c.dot(x + dx, y + dy, EMBER[1])
    c.dot(x, y, EMBER[2])


# 32x24, feet on the bottom row, facing right.
def mite(c, f):
    bob = (0, 1, 0, 1)[f]
    for i, x in enumerate((9, 15, 21)):
        step = (-2, 0, 2, 0)[(f + i * 2) % 4]
        c.paint(line(x, 17 + bob, x + step, 22, 2), SOOT)
    for x, y, lean in ((6, 11, -4), (10, 6, -3), (16, 4, 0), (22, 6, 2)):
        c.paint(poly((x - 3, y + 6 + bob), (x + lean, y - 2 + bob), (x + 4, y + 5 + bob)), SOOT)
    c.paint(ellipse(15.5, 13.5 + bob, 10.5, 7.5), SOOT)
    for x, y in ((10, 16), (11, 15), (12, 16), (13, 17), (20, 18)):
        c.dot(x, y + bob, EMBER[0])
    eye(c, 17, 11 + bob, True)
    eye(c, 23, 11 + bob, True)


# 48x40, centred, four wingbeats.
def moth(c, f):
    lift = (-11, -5, 5, -5)[f]
    for s in (-1, 1):
        def m(x, y):
            return (23.5 + s * x, y)
        upper = poly(m(3, 17), m(12, 8 + lift), m(23, 6 + lift), m(22, 17 + lift * 0.5), m(14, 22), m(4, 22))
        lower = poly(m(3, 22), m(16, 23 + lift * 0.3), m(17, 30 + lift * 0.3), m(10, 34), m(4, 27))
        c.paint(lower, WING)
        c.paint(upper, WING)
        spot = m(15, 14 + lift * 0.6)
        c.paint(ellipse(spot[0], spot[1], 3.2, 2.8), EMBER)
        c.dot(spot[0], spot[1], (30, 16, 40))
        for x0, y0, x1, y1 in ((2, 13, 6, 6), (6, 6, 10, 5)):
            c.paint(line(*m(x0, y0), *m(x1, y1)), FUZZ, outline=False)
        c.paint(line(*m(3, 30), *m(6, 36)), SOOT)
    c.paint(ellipse(23.5, 27, 4, 8), SOOT)
    for y in (27, 30, 33):
        for x in range(21, 27):
            c.dot(x, y, SOOT[2])
    c.paint(ellipse(23.5, 20.5, 6, 4), FUZZ)
    c.paint(ellipse(23.5, 15.5, 5.5, 4.5), SOOT)
    eye(c, 20, 14, True)
    eye(c, 26, 14, True)


# 72x56, feet on the bottom row, facing right.
# 0-1 waiting, 2 winding up, 3-4 charging, 5-6 panting with its heart bare.
def sentry(c, f):
    lean = (0, 0, -5, 6, 7, 4, 4)[f]
    drop = (0, 1, 1, 2, 2, 8, 9)[f]
    stride = (0, 0, 0, 6, -6, 0, 0)[f]
    for hip, foot in ((25, 23 - stride), (33, 36 + stride)):
        c.paint(line(hip, 40 + drop // 2, foot, 50, 4), IRON)
        c.paint(poly((foot - 3, 49), (foot + 4, 49), (foot + 6, 55), (foot - 3, 55)), IRON)
    hx, hy = 29 + lean, 15 + drop
    # cloak, then tabard
    c.paint(poly((hx - 7, hy + 7), (hx + 4, hy + 8), (24, 46), (19, 43), (17, 48), (14, 42), (10, 45), (hx - 12, hy + 14)), CLOTH)
    c.paint(poly((hx - 9, hy + 7), (hx + 9, hy + 7), (38, 42), (34, 39), (31, 45), (27, 40), (22, 43)), CLOTH)
    c.paint(line(22, 37 + drop // 2, 37, 37 + drop // 2, 2), BRASS)
    c.paint(ellipse(hx - 9, hy + 10, 5, 4), IRON)
    c.paint(ellipse(hx + 9, hy + 10, 4, 3.5), IRON)
    if f >= 5:
        c.paint(ellipse(hx + 1, hy + 17, 4, 4), EMBER)
    for x, y in ((hx - 11, hy + 13), (hx - 10, hy + 16), (hx - 10, hy + 19), (hx - 9, hy + 22), (21, 44), (21, 46)):
        c.paint({(x, y), (x, y + 1)}, WEED, outline=False)
    # diving helmet
    c.paint(ellipse(hx, hy, 10, 9.5), BRASS)
    c.paint(poly((hx - 8, hy + 7), (hx + 8, hy + 7), (hx + 10, hy + 11), (hx - 10, hy + 11)), BRASS)
    c.paint(ellipse(hx + 4, hy + 1, 5.5, 5), IRON)
    c.paint(ellipse(hx + 4.5, hy + 1, 3.6, 3.2), SOOT, outline=False, shade=False)
    if f >= 5:
        c.dot(hx + 3, hy + 2, EMBER[0])
        c.dot(hx + 6, hy + 2, EMBER[0])
    else:
        eye(c, hx + 2, hy)
        eye(c, hx + 6, hy)
    c.paint(line(hx - 1, hy - 13, hx - 1, hy - 9, 3), BRASS)
    for x, y in ((hx - 7, hy - 3), (hx - 6, hy - 4), (hx - 7, hy + 4), (hx + 1, hy - 7)):
        c.dot(x, y, FUZZ[2])
    # pike
    if f >= 5:
        butt, tip = (22, 47), (60, 53)
    elif f == 2:
        butt, tip = (6, hy + 14), (44, hy + 19)
    else:
        butt, tip = (14 + lean, hy + 19), (56 + min(lean, 0), hy + 16)
    c.paint(line(*butt, *tip, 2), WOOD)
    c.paint(poly((tip[0] - 1, tip[1] - 4), (tip[0] + 8, tip[1] + 0.5), (tip[0] - 1, tip[1] + 5)), IRON)
    hand = (butt[0] + (tip[0] - butt[0]) * 0.45, butt[1] + (tip[1] - butt[1]) * 0.45)
    c.paint(line(hx + 7, hy + 11, hand[0], hand[1], 3), CLOTH)
    c.paint(ellipse(hand[0], hand[1], 2.5, 2.5), SKIN)


def save(path, width, height, pixels):
    rows = b"".join(b"\0" + b"".join(bytes(pixels.get((x, y), (0, 0, 0, 0))) for x in range(width)) for y in range(height))
    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data))
    pathlib.Path(path).write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(rows, 9)) + chunk(b"IEND", b""))


SHEETS = {"soot_mite": (mite, 32, 24, 4), "lamp_moth": (moth, 48, 40, 4),
          "drowned_sentry": (sentry, 72, 56, 7)}  # The Tollkeeper is drawn by make_boss_art.py.

# Guarded so make_room_art.py can run_path() this file for its drawing helpers
# without rewriting every enemy sheet as a side effect.
if __name__ == "__main__":
    preview, preview_w, preview_y = {}, 0, 0
    for name, (draw, w, h, count) in SHEETS.items():
        sheet = {}
        for f in range(count):
            canvas = Canvas(w, h)
            draw(canvas, f)
            for (x, y), colour in canvas.px.items():
                sheet[(x + f * w, y)] = colour
        save("sprite/enemies/%s.png" % name, w * count, h, sheet)
        for (x, y), colour in sheet.items():
            preview[(x, y + preview_y)] = colour
        preview_w, preview_y = max(preview_w, w * count), preview_y + h + 4

    if len(sys.argv) > 1:
        big = {}
        scale = 3
        for x in range(preview_w * scale):
            for y in range(preview_y * scale):
                big[(x, y)] = preview.get((x // scale, y // scale), (40, 66, 90, 255))
        save(sys.argv[1], preview_w * scale, preview_y * scale, big)
