"""Draws the castle room pixel art in sprite/rooms/. Run from the project root:
python tools/make_room_art.py

Every room uses the same pieces in its own colours. The walls stay dim, so that everything
the player can stand on, fight or use is brighter than what is behind it. Warm light comes
only from lamps. One art pixel is two world units.
"""
import math, pathlib, random, runpy

art = runpy.run_path(str(pathlib.Path(__file__).with_name("make_enemy_art.py")), run_name="art")
Canvas, ellipse, poly, line, save = (art[n] for n in ("Canvas", "ellipse", "poly", "line", "save"))

IRON = ((16, 18, 28), (38, 44, 58), (72, 84, 104))
BRASS = ((84, 58, 34), (148, 108, 54), (220, 176, 96))
CLOTH = ((48, 22, 38), (76, 32, 50), (108, 48, 62))
WOOD = ((44, 30, 26), (80, 54, 40), (122, 88, 62))
TEAL_CLOTH = ((14, 40, 46), (22, 62, 68), (36, 90, 92))

MOON_BLUE = ((20, 34, 64), (28, 46, 84), (36, 62, 102), (48, 80, 122), (64, 104, 142))
DUSK = ((40, 28, 58), (58, 36, 70), (84, 46, 76), (118, 62, 78), (156, 88, 80))

# wall, mortar, brick, dressed stone, shadow, the lit top edge of a ledge
THEMES = {
    "cellar": dict(wall=(23, 32, 35), mortar=(18, 25, 29), brick=(29, 40, 42),
                   stone=((34, 48, 50), (52, 72, 72), (84, 108, 102)),
                   dark=((11, 17, 20), (17, 25, 29), (28, 40, 44)), edge=(146, 182, 150),
                   sky=MOON_BLUE, sea=((18, 62, 72), (56, 132, 136))),
    "ferry": dict(wall=(23, 30, 51), mortar=(18, 24, 42), brick=(29, 37, 61),
                  stone=((33, 43, 68), (50, 64, 96), (80, 102, 136)),
                  dark=((12, 15, 29), (19, 23, 41), (30, 36, 60)), edge=(150, 188, 214),
                  sky=MOON_BLUE, sea=((20, 46, 74), (60, 112, 140))),
    "workshop": dict(wall=(38, 29, 29), mortar=(30, 22, 23), brick=(48, 36, 34),
                     stone=((54, 40, 36), (80, 60, 50), (118, 92, 72)),
                     dark=((19, 13, 15), (28, 20, 22), (44, 32, 32)), edge=(206, 170, 122),
                     sky=MOON_BLUE, sea=None),
    "market": dict(wall=(34, 25, 38), mortar=(28, 20, 32), brick=(42, 30, 44),
                   stone=((48, 36, 50), (72, 54, 68), (108, 84, 94)),
                   dark=((20, 14, 24), (28, 20, 32), (42, 30, 44)), edge=(196, 152, 150),
                   sky=DUSK, sea=((44, 28, 52), (112, 66, 78))),
}


def box(x, y, w, h):
    return {(i, j) for i in range(int(x), int(x + w)) for j in range(int(y), int(y + h))}


def fill(c, cells, colour):
    for x, y in cells:
        if 0 <= x < c.w and 0 <= y < c.h:
            c.px[(x, y)] = colour + (255,)


def arch(cx, top, half, bottom):
    """A pointed arch."""
    spring = top + int(half * 1.3)
    cells = box(cx - half, spring, half * 2 + 1, bottom - spring)
    for y in range(top, spring):
        t = (y - top) / (spring - top)
        reach = int(half * math.sin(t * math.pi / 2) ** 0.8)
        cells |= box(cx - reach, y, reach * 2 + 1, 1)
    return cells


class Room:
    """A backdrop canvas addressed in world coordinates."""

    def __init__(self, theme, left, top, right, bottom, seed):
        self.t = THEMES[theme]
        self.left, self.top = left, top
        self.c = Canvas((right - left) // 2, (bottom - top) // 2)
        self.rng = random.Random(seed)
        self._wall()

    def x(self, world):
        return int((world - self.left) / 2)

    def y(self, world):
        return int((world - self.top) / 2)

    def _wall(self):
        """Mostly plain stone; a few patches of brick keep it from being flat."""
        c, rng = self.c, self.rng
        fill(c, box(0, 0, c.w, c.h), self.t["wall"])
        for _ in range(c.w * c.h // 9000):
            cx, cy = rng.randrange(c.w), rng.randrange(20, c.h)
            for row in range(rng.randrange(3, 7)):
                start = cx - rng.randrange(8, 34)
                for brick in range(rng.randrange(1, 5)):
                    left = start + brick * 17 + (row % 2) * 8
                    fill(c, box(left, cy + row * 8, 16, 7), self.t["mortar"])
                    fill(c, box(left, cy + row * 8, 15, 6), self.t["brick"])
        # the roof disappears into the dark
        for y in range(0, 90):
            for x in range(c.w):
                if (x * 7 + y * 13) % 90 > y:
                    c.px[(x, y)] = self.t["dark"][0] + (255,)

    def bricks(self, x, y, w, h):
        """A wall laid with every course showing, for rooms inside the castle's works."""
        c, left, top = self.c, self.x(x), self.y(y)
        area = box(left, top, w // 2, h // 2)
        fill(c, area, self.t["mortar"])
        for row in range(h // 16 + 1):
            for i in range(w // 34 + 2):
                brick = box(left + i * 17 - (row % 2) * 8, top + row * 8, 16, 7) & area
                fill(c, brick, self.t["brick"] if (i * 5 + row * 3) % 7 else self.t["wall"])

    def window(self, x, top, bottom, half, moon=False, bars=True):
        """An arch opening onto the night: sky, and the sea where the room allows it."""
        c, rng, t = self.c, self.rng, self.t
        cx, top, bottom, half = self.x(x), self.y(top), self.y(bottom), half // 2
        fill(c, arch(cx, top - 9, half + 9, bottom), t["stone"][0])
        fill(c, arch(cx, top - 6, half + 6, bottom), t["stone"][1])
        fill(c, arch(cx, top - 1, half + 1, bottom), t["dark"][0])
        opening = arch(cx, top, half, bottom)
        horizon = top + int((bottom - top) * 0.68) if t["sea"] else bottom
        sky = t["sky"]
        for px, py in opening:
            if py < horizon:
                step = max(0.0, (py - top) / max(1, horizon - top)) * (len(sky) - 1)
                i = min(int(step), len(sky) - 2)
                colour = sky[i + 1] if step - i > 0.5 + ((px + py) % 2) * 0.25 else sky[i]
            else:
                colour = t["sea"][0] if (py - horizon) % 5 else t["sea"][1]
            if 0 <= px < c.w and 0 <= py < c.h:
                c.px[(px, py)] = colour + (255,)
        if moon:
            mx, my = cx + half // 3, top + half
            warm = sky is DUSK
            fill(c, ellipse(mx, my, 13, 13) & opening, (240, 206, 160) if warm else (188, 214, 224))
            fill(c, ellipse(mx - 4, my - 3, 3, 3), (220, 180, 140) if warm else (160, 190, 206))
            if t["sea"]:
                for py in range(horizon + 3, bottom, 4):
                    width = 3 + (py - horizon) // 9
                    fill(c, box(mx - width + rng.randrange(-3, 4), py, width * 2, 1) & opening, t["sea"][1])
        for _ in range(half):
            px, py = rng.randrange(cx - half, cx + half), rng.randrange(top + 4, max(top + 8, horizon - 12))
            if (px, py) in opening:
                c.dot(px, py, (164, 180, 204))
        if bars:
            for px in range(cx - half + 7, cx + half, 14):
                fill(c, box(px, top, 2, horizon - top + 8) & opening, t["dark"][1])
            fill(c, box(cx - half, (top + horizon) // 2, half * 2 + 1, 3) & opening, t["dark"][1])
        fill(c, box(cx - half - 12, bottom - 5, half * 2 + 25, 5), t["stone"][1])

    def pillar(self, x, bottom, top=-150):
        c, t = self.c, self.t
        cx, top, bottom = self.x(x), self.y(top), self.y(bottom)
        for offset, width, tone in ((-13, 26, 0), (-10, 20, 1), (-10, 3, 2)):
            fill(c, box(cx + offset, top, width, bottom - top), t["stone"][tone])
        fill(c, box(cx + 6, top, 4, bottom - top), t["stone"][0])
        for y in range(top + 30, bottom - 20, 34):
            fill(c, box(cx - 13, y, 26, 2), t["stone"][0])
        for y, width in ((top - 8, 38), (bottom - 12, 36)):
            c.paint(box(cx - width // 2, y, width, 12), t["stone"])
        for side in (-1, 1):
            for i in range(70):
                fill(c, box(cx + side * (8 + i), top - 8 - int(46 * math.sin(i / 70 * math.pi / 2)), 3, 5), t["stone"][0])

    def lamp(self, x, y):
        """A wall lantern, and the pool of warm light it throws on the stone."""
        c, cx, cy = self.c, self.x(x), self.y(y)
        for px, py in box(cx - 34, cy - 30, 69, 61):
            d = math.hypot(px - cx, (py - cy) * 1.15)
            if d < 34 and (d < 20 or (px + py) % 2 == 0) and (px, py) in c.px:
                k = 1.0 - d / 34
                r, g, b = c.px[(px, py)][:3]
                c.px[(px, py)] = (min(255, int(r + 70 * k)), min(255, int(g + 38 * k)), int(b + 6 * k), 255)
        fill(c, box(cx - 1, cy - 14, 2, 6), IRON[2])
        c.paint(box(cx - 5, cy - 8, 11, 14), BRASS)
        fill(c, box(cx - 3, cy - 6, 7, 10), (255, 184, 82))
        fill(c, box(cx - 1, cy - 3, 3, 5), (255, 236, 170))
        c.paint(poly((cx - 7, cy - 8), (cx, cy - 14), (cx + 8, cy - 8)), IRON)

    def banner(self, x, y, cloth=CLOTH, length=58):
        c, cx, y = self.c, self.x(x), self.y(y)
        fill(c, box(cx - 13, y, 27, 3), BRASS[1])
        c.paint(poly((cx - 11, y + 3), (cx + 11, y + 3), (cx + 11, y + length), (cx + 4, y + length - 8),
                     (cx, y + length + 5), (cx - 5, y + length - 7), (cx - 11, y + length - 1)), cloth)
        c.paint(ellipse(cx, y + 24, 6, 6), BRASS)
        fill(c, box(cx - 1, y + 21, 3, 7), cloth[1])

    def chain(self, x, length, top=None):
        cx, y0 = self.x(x), 0 if top is None else self.y(top)
        for y in range(y0, y0 + length, 7):
            if (y // 7) % 2:
                fill(self.c, ellipse(cx, y + 4, 2.5, 4) - ellipse(cx, y + 4, 0.8, 2), IRON[2])
            else:
                fill(self.c, box(cx - 1, y, 2, 8), IRON[2])

    def crate(self, x, floor, size):
        c, left, size = self.c, self.x(x), size // 2
        top = self.y(floor) - size
        c.paint(box(left, top, size, size), WOOD)
        c.paint(line(left + 2, top + size - 3, left + size - 3, top + 2, 2), (WOOD[0],) * 3, outline=False)

    def barrel(self, x, floor):
        c, left, y = self.c, self.x(x), self.y(floor)
        c.paint(box(left, y - 20, 14, 20) | ellipse(left + 6.5, y - 10, 8, 9), WOOD)
        for band in (y - 17, y - 5):
            fill(c, box(left - 1, band, 16, 2), IRON[1])

    def gear(self, x, y, radius):
        c, cx, cy = self.c, self.x(x), self.y(y)
        for i in range(8):
            a = math.tau * i / 8
            c.paint(line(cx, cy, cx + (radius + 4) * math.cos(a), cy + (radius + 4) * math.sin(a), 5), IRON, outline=False)
        c.paint(ellipse(cx, cy, radius, radius), IRON)
        fill(c, ellipse(cx, cy, radius * 0.45, radius * 0.45), self.t["dark"][0])
        fill(c, box(cx - radius // 2, cy - 1, radius, 3), IRON[2])


def cellar():
    r = Room("cellar", 0, -560, 2400, 660, 21)
    for x, top, half in ((720, -40, 44), (1420, -260, 52), (1780, -20, 40)):
        r.window(x, top, 460, half, moon=x == 1420)
    r.window(320, 130, 460, 112, bars=True)
    for x in (100, 540, 1180, 1620, 2040, 2340):
        r.pillar(x, 460, -330)
    for x, y in ((540, 300), (1180, 250), (1620, 300), (2040, -250), (2260, -250)):
        r.lamp(x, y)
    for x, length in ((240, 90), (640, 60), (900, 120), (1300, 70), (1560, 140), (2180, 80)):
        r.chain(x, length)
    for x in (1900, 1934, 2240):
        r.barrel(x, 460)
    r.crate(1966, 460, 40)
    r.crate(2274, 460, 32)
    return r.c


def ferry():
    r = Room("ferry", -200, -480, 1660, 830, 5)
    for x in (610, 830, 1050):
        r.window(x, -100, 236, 62, moon=x == 1050)
    r.window(1300, 340, 700, 56)
    for x in (-60, 460, 720, 940, 1180, 1470):
        r.pillar(x, 700)
    # the viewpoint: the great lamp's tower, seen across the water
    r.window(184, 60, 322, 130, bars=False)
    c, x, sea = r.c, r.x(196), r.y(60) + int((r.y(322) - r.y(60)) * 0.68)
    fill(c, poly((x - 42, sea), (x - 16, sea - 9), (x + 24, sea - 6), (x + 44, sea)), r.t["dark"][1])
    c.paint(poly((x - 9, sea - 6), (x - 5, sea - 62), (x + 6, sea - 62), (x + 10, sea - 6)), r.t["stone"])
    c.paint(box(x - 8, sea - 66, 17, 4), IRON)
    c.paint(box(x - 4, sea - 75, 9, 9), IRON)
    c.paint(poly((x - 6, sea - 75), (x, sea - 83), (x + 7, sea - 75)), IRON)
    for x, y in ((460, 560), (940, 330), (1180, 330), (1470, -120), (720, 560)):
        r.lamp(x, y)
    for x in (330, 1240):
        r.banner(x, -260, TEAL_CLOTH)
    for x, length in ((100, 70), (560, 40), (720, 90), (940, 100), (1140, 60), (1400, 50)):
        r.chain(x, length)
    # the old ticket booth, a hollow arch under the climbing ledges
    fill(c, box(r.x(186), r.y(487), 122, 106), r.t["dark"][1])
    fill(c, arch(r.x(308), r.y(540), 30, r.y(700)), r.t["dark"][0])
    # cargo nobody came back for
    for x, floor, size in ((752, 700, 44), (798, 700, 32), (764, 656, 32), (1190, 700, 38)):
        r.crate(x, floor, size)
    r.barrel(846, 700)
    r.barrel(878, 700)
    return r.c


def workshop():
    r = Room("workshop", 0, -170, 1800, 830, 9)
    for x, half in ((300, 46), (690, 60), (1270, 70), (1600, 40)):
        r.window(x, 40, 370, half, moon=x == 690)
    for x in (150, 500, 940, 1100, 1450, 1740):
        r.pillar(x, 391, 30)
    for x in (500, 940, 1450):
        r.lamp(x, 250)
    for x, length in ((220, 60), (420, 100), (840, 80), (1160, 90), (1380, 60)):
        r.chain(x, length)
    # the flooded workshop under the walkway
    r.bricks(16, 391, 1008, 310)
    c = r.c
    c.paint(box(r.x(16), r.y(408), 504, 6), IRON)
    for x in (180, 420, 660, 900):
        c.paint(box(r.x(x), r.y(404), 5, 10), IRON)
    r.gear(428, 486, 17)
    r.gear(480, 526, 11)
    c.paint(box(r.x(600), r.y(450), 66, 38), WOOD)
    c.paint(box(r.x(620), r.y(462), 3, 23) | box(r.x(612), r.y(462), 11, 5), IRON)
    c.paint(box(r.x(654), r.y(466), 3, 22) | ellipse(r.x(656) + 1, r.y(464), 4, 4), IRON)
    c.paint(ellipse(r.x(698), r.y(488), 9, 9) - ellipse(r.x(698), r.y(488), 6, 6), BRASS)
    c.paint(box(r.x(152), r.y(470), 24, 3), WOOD)
    for i in range(3):
        c.paint(box(r.x(156 + i * 14), r.y(454), 5, 8), TEAL_CLOTH)
    r.lamp(780, 470)
    r.lamp(230, 560)
    r.barrel(392, 680)
    r.barrel(422, 680)
    # the tide basin's stone wall, with its painted depth gauge
    r.bricks(1040, 390, 452, 312)
    fill(c, box(r.x(1462), r.y(396), 5, 142), (170, 156, 128))
    for y in range(402, 680, 26):
        fill(c, box(r.x(1462), r.y(y), 3, 2), (52, 46, 42))
    for y in (402, 584):
        fill(c, box(r.x(1454), r.y(y), 12, 2), (168, 68, 58))
    return r.c


def market():
    r = Room("market", 0, -381, 2520, 405, 11)
    for x, top, half in ((310, -40, 68), (1760, -110, 104), (2420, -40, 68)):
        r.window(x, top, 405, half)
    r.window(2150, -160, 405, 156, moon=True)
    for x in (30, 560, 1140, 1610, 1915, 2330, 2500):
        r.pillar(x, 405)
    c = r.c
    # the cashier's booth: a dark barred recess behind the sigil
    fill(c, box(r.x(780), r.y(34), 178, 92), r.t["dark"][1])
    for x in range(r.x(806), r.x(1045), 12):
        fill(c, box(x, r.y(36), 2, 60), IRON[2])
    fill(c, box(r.x(780), r.y(30), 178, 4), r.t["stone"][1])
    # the pit behind the tide basin
    fill(c, box(r.x(1152), r.y(80), 226, 86), r.t["dark"][0])
    for y in range(r.y(96), r.y(250), 14):
        fill(c, box(r.x(1152), y, 226, 1), r.t["dark"][1])
    for x, y in ((150, 200), (560, 190), (1140, 0), (1610, 0), (1915, 130), (2330, 130)):
        r.lamp(x, y)
    for x in (430, 690, 1840, 2440):
        r.banner(x, -190)
    for x, length in ((250, 60), (700, 40), (1020, 74), (1520, 50), (1850, 70), (2040, 44), (2270, 56), (2390, 36)):
        r.chain(x, length)
    return c


def archive():
    """The lower stacks: dry reading galleries above a drowned catalogue."""
    r = Room("cellar", -160, -160, 2512, 848, 57)
    for x, top, bottom in ((420, -38, 312), (1190, -86, 220), (1810, -20, 410)):
        r.window(x, top, bottom, 62, moon=x == 1190)
    for x in (42, 548, 1028, 1360, 1640, 1940, 2300):
        r.pillar(x, 726, -72)
    for x in (330, 1110, 1872, 2224):
        r.banner(x, -26, TEAL_CLOTH, 42)
    # Books are grouped by shelf bay. Gaps, leaning spines and submerged
    # brass catalogue plates keep the stacks legible through the water.
    for left, floor, rows in ((215, 365, 4), (570, 462, 3),
                              (1028, 462, 5), (1210, 722, 5), (1524, 722, 4),
                              (1770, 461, 3), (2190, 398, 4)):
        x, y = r.x(left), r.y(floor)
        width = 63
        fill(r.c, box(x, y - rows * 19, width, rows * 19), (16, 26, 32))
        for side in (x, x + width - 3):
            fill(r.c, box(side, y - rows * 19, 3, rows * 19), WOOD[1])
        for row in range(rows):
            base = y - row * 19 - 3
            fill(r.c, box(x - 2, base, width + 4, 3), WOOD[1])
            fill(r.c, box(x + 25, base, 9, 2), BRASS[1])
            for i in range(10):
                if r.rng.random() < 0.18:
                    continue
                spine = x + 4 + i * 5
                h = r.rng.randint(9, 15)
                tone = r.rng.choice(((87, 57, 49), (53, 76, 73), (90, 76, 55), (49, 61, 78)))
                fill(r.c, box(spine, base - h, 4, h), tone)
                fill(r.c, box(spine, base - h + 2, 3, 1), BRASS[1])
        fill(r.c, box(x - 2, y - rows * 19, width + 4, 3), WOOD[2])
    for x, y in ((250, 110), (607, 182), (1060, 182), (1938, 208), (2296, 208)):
        r.lamp(x, y)
    # Salt residue just above the old waterline in the lower stacks.
    for _ in range(95):
        x = r.rng.randrange(r.x(1184), r.x(1760))
        y = r.y(513) + r.rng.randrange(-2, 3)
        fill(r.c, box(x, y, r.rng.randrange(2, 8), 1), (59, 82, 80))
    return r.c


def stone_tiles(name, t):
    """The body of a stone block, and the lit edge that marks where feet can go."""
    body = Canvas(32, 32)
    fill(body, box(0, 0, 32, 32), t["dark"][0])
    for row in range(4):
        for i in range(-1, 3):
            left = i * 16 + (row % 2) * 8
            fill(body, box(left, row * 8, 15, 7) & box(0, 0, 32, 32), t["stone"][0])
            fill(body, box(left, row * 8, 15, 1) & box(0, 0, 32, 32), t["stone"][1])
    cap = Canvas(32, 7)
    fill(cap, box(0, 0, 32, 7), t["stone"][1])
    fill(cap, box(0, 0, 32, 1), t["edge"])
    fill(cap, box(0, 1, 32, 2), t["stone"][2])
    fill(cap, box(0, 6, 32, 1), t["dark"][0])
    for x in (0, 16):
        fill(cap, box(x, 3, 1, 3), t["stone"][0])
    return {name + "_body": body, name + "_cap": cap}


def tile(width, height, material, top, seams):
    c = Canvas(width, height)
    fill(c, box(0, 0, width, height), material[1])
    fill(c, box(0, 0, width, 1), top)
    fill(c, box(0, 1, width, 1), material[2])
    fill(c, box(0, height - 2, width, 2), material[0])
    for x in seams:
        fill(c, box(x, 2, 1, height - 2), material[0])
    return c


def water():
    rng = random.Random(5)
    c = Canvas(64, 100)
    for y in range(100):
        depth = y / 99
        fill(c, box(0, y, 64, 1), (int(20 - 10 * depth), int(44 - 26 * depth), int(68 - 34 * depth)))
    fill(c, box(0, 0, 64, 1), (104, 164, 184))
    for _ in range(34):
        x, y = rng.randrange(64), rng.randrange(4, 74)
        for i in range(rng.randrange(4, 12)):
            c.dot((x + i) % 64, y, (52, 100, 126) if y < 30 else (30, 62, 90))
    return c


def door_leaf():
    """The left half of the arched oak door; the right one is its mirror."""
    c = Canvas(20, 53)
    cells = {(x, y) for x in range(20) for y in range(53) if y >= 20 - math.sqrt(400 - (20 - x - 0.5) ** 2)}
    fill(c, cells, WOOD[1])
    for x in range(0, 20, 5):
        fill(c, box(x, 0, 1, 53) & cells, WOOD[0])
        fill(c, box(x + 1, 0, 1, 53) & cells, WOOD[2])
    for y in (20, 42):
        fill(c, box(0, y, 14, 3) & cells, IRON[1])
        fill(c, box(1, y + 1, 1, 1), IRON[2])
        fill(c, box(8, y + 1, 1, 1), IRON[2])
    fill(c, ellipse(16, 33, 2.6, 2.6) - ellipse(16, 33, 1.2, 1.2), BRASS[2])
    return c


def door_frame():
    """Cut stone around the opening, 68 by 64, with the threshold on its bottom row."""
    c = Canvas(68, 64)
    t = ((52, 56, 74), (84, 90, 112), (130, 136, 156))
    opening = ellipse(33.5, 31, 20, 20) & box(0, 0, 68, 31) | box(14, 31, 40, 33)
    for i in range(9):
        a0, a1 = math.pi + math.pi * i / 9 + 0.03, math.pi + math.pi * (i + 1) / 9 - 0.03
        reach = 31 if i == 4 else 27.5
        stone = poly(*[(33.5 + r * math.cos(a), 31 + r * math.sin(a)) for r, a in
                       ((19, a0), (reach, a0), (reach, a1), (19, a1))]) - opening
        c.paint(stone, t)
    for x in (6, 54):
        for y in (31, 42, 53):
            c.paint(box(x, y, 8, 10), t)
    fill(c, box(3, 62, 62, 2), t[2])
    return c


def lantern(lit):
    c = Canvas(9, 16)
    fill(c, box(4, 0, 1, 4), IRON[2])
    c.paint(box(1, 5, 7, 9), BRASS if lit else IRON)
    fill(c, box(2, 6, 5, 7), (255, 190, 90) if lit else (24, 32, 44))
    if lit:
        fill(c, box(3, 8, 3, 3), (255, 240, 180))
    c.paint(poly((0, 5), (4, 2), (9, 5)), IRON)
    fill(c, box(1, 14, 7, 2), IRON[1])
    return c


pieces = {
    "cellar": cellar(),
    "ferry": ferry(),
    "workshop": workshop(),
    "market": market(),
    "archive": archive(),
    "plank": tile(44, 10, WOOD, (214, 170, 116), (0, 22)),
    "pier": tile(30, 22, THEMES["market"]["stone"], THEMES["market"]["edge"], (0, 15)),
    "water": water(),
    "door_leaf": door_leaf(),
    "door_frame": door_frame(),
    "lantern_lit": lantern(True),
    "lantern_dark": lantern(False),
}
for theme, colours in THEMES.items():
    pieces.update(stone_tiles(theme, colours))
for name, canvas in pieces.items():
    save("sprite/rooms/%s.png" % name, canvas.w, canvas.h, canvas.px)
