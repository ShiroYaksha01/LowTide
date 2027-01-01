"""Draws the castle room pixel art in sprite/rooms/. Run from the project root:
python tools/make_room_art.py [cellar ferry workshop market archive]

Every room is a wall of the same dungeon in its own stone, opened onto one harbour that is
drawn behind it (dungeon_paint.py). Walls are painted in plain tones with a normal map, and
Godot's lamps make the dark and the light. One art pixel is two world units.
"""
import math, pathlib, random, runpy, sys

import numpy as np
from PIL import Image

sys.path.insert(0, str(pathlib.Path(__file__).parent))
import dungeon_paint as paint

art = runpy.run_path(str(pathlib.Path(__file__).with_name("make_enemy_art.py")), run_name="art")
Canvas, ellipse, poly, line, save = (art[n] for n in ("Canvas", "ellipse", "poly", "line", "save"))

IRON = ((16, 18, 28), (38, 44, 58), (72, 84, 104))
BRASS = ((84, 58, 34), (148, 108, 54), (220, 176, 96))
CLOTH = ((48, 22, 38), (76, 32, 50), (108, 48, 62))
WOOD = ((44, 30, 26), (80, 54, 40), (122, 88, 62))
TEAL_CLOTH = ((14, 40, 46), (22, 62, 68), (36, 90, 92))

# the wall's own colour, the walkable stone, the lit top edge of a ledge
THEMES = {
    "cellar": dict(base=(82, 98, 104), stone=(88, 104, 108), edge=(196, 222, 206),
                   dark=((11, 17, 20), (17, 25, 29), (28, 40, 44))),
    "ferry": dict(base=(80, 94, 118), stone=(84, 98, 124), edge=(190, 218, 236),
                  dark=((12, 15, 29), (19, 23, 41), (30, 36, 60))),
    "workshop": dict(base=(104, 94, 88), stone=(110, 96, 86), edge=(236, 204, 160),
                     dark=((19, 13, 15), (28, 20, 22), (44, 32, 32))),
    "market": dict(base=(96, 88, 108), stone=(102, 90, 108), edge=(226, 192, 196),
                   dark=((20, 14, 24), (28, 20, 32), (42, 30, 44))),
    "archive": dict(base=(80, 98, 94), stone=(84, 102, 96), edge=(190, 220, 200),
                    dark=((11, 17, 20), (17, 25, 29), (28, 40, 44))),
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
    """A backdrop addressed in world coordinates: a stone wall, with props painted over it."""

    def __init__(self, theme, left, top, right, bottom, seed):
        self.t = THEMES[theme]
        self.left, self.top = left, top
        self.c = Canvas((right - left) // 2, (bottom - top) // 2)
        self.wall = paint.Wall(self.c.w, self.c.h, self.t["base"], seed)
        self.rng = random.Random(seed)

    def x(self, world):
        return int((world - self.left) / 2)

    def y(self, world):
        return int((world - self.top) / 2)

    def arch(self, x, top, bottom, half, bars=False):
        self.wall.arch(self.x(x), self.y(top), half // 2, self.y(bottom), bars)

    def arcade(self, piers, top, bottom, rise=150, ends=()):
        """Columns with a vault rib leaping between each pair, and on to the wall at each end."""
        for x in piers:
            self.wall.pier(self.x(x), self.y(top), self.y(bottom))
        reach = sorted((*piers, *ends))
        for a, b in zip(reach, reach[1:]):
            self.wall.rib(self.x(a), self.x(b), self.y(top) + 4, rise // 2)

    def cell(self, x, floor, half=72, tall=164, open_door=False):
        self.wall.cell(self.x(x), self.y(floor), half // 2, tall // 2, open_door)

    def drain(self, x, y, radius=34):
        self.wall.drain(self.x(x), self.y(y), radius // 2)

    def cage(self, x, top, length, dead=True):
        self.wall.cage(self.x(x), self.y(top), length // 2, dead)

    def shackles(self, x, y, drop=60):
        self.wall.shackles(self.x(x), self.y(y), drop // 2)

    def chain(self, x, top, length):
        self.wall.chain(self.x(x), self.y(top), length // 2)

    def lamp(self, x, y):
        """An iron wall lantern. Godot lights it."""
        c, cx, cy = self.c, self.x(x), self.y(y)
        fill(c, box(cx - 1, cy - 14, 2, 6), IRON[2])
        c.paint(box(cx - 5, cy - 8, 11, 14), BRASS)
        fill(c, box(cx - 3, cy - 6, 7, 10), (255, 196, 96))
        fill(c, box(cx - 1, cy - 3, 3, 5), (255, 240, 190))
        c.paint(poly((cx - 7, cy - 8), (cx, cy - 14), (cx + 8, cy - 8)), IRON)

    def finish(self, floor, tide=None, moss=70):
        """Age the wall, then lay the props over it."""
        self.wall.moss(self.y(floor), moss // 2)
        if tide is not None:
            self.wall.tide_line(self.y(tide))
        self.wall.weather()
        image = self.wall.image()
        props = Image.new("RGBA", image.size)
        for (x, y), colour in self.c.px.items():
            if 0 <= x < self.c.w and 0 <= y < self.c.h:
                props.putpixel((x, y), colour)
        image.alpha_composite(props)
        return image, paint.normals(self.wall.height)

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

    def gear(self, x, y, radius):
        c, cx, cy = self.c, self.x(x), self.y(y)
        for i in range(8):
            a = math.tau * i / 8
            c.paint(line(cx, cy, cx + (radius + 4) * math.cos(a), cy + (radius + 4) * math.sin(a), 5), IRON, outline=False)
        c.paint(ellipse(cx, cy, radius, radius), IRON)
        fill(c, ellipse(cx, cy, radius * 0.45, radius * 0.45), self.t["dark"][0])
        fill(c, box(cx - radius // 2, cy - 1, radius, 3), IRON[2])


def cellar():
    """R1: the cells, the drowned undercroft and the water gate."""
    r = Room("cellar", -1840, -600, 2600, 940, 21)
    # the cell the Lamplighter wakes in, and its neighbours
    for x, is_open in ((-1640, True), (-1440, False), (-1260, False)):
        r.cell(x, 460, open_door=is_open)
    # the undercroft opens onto the harbour
    for x, top in ((-900, -330), (-560, -330)):
        r.arch(x, top, 470, 136)
    r.arch(-190, -200, 420, 92, bars=True)
    r.arcade((-1100, -730, -390, -60), -250, 800, ends=(-1360, 100))
    r.drain(-770, 546)
    # the water gate
    r.arch(300, -60, 440, 190, bars=True)
    r.arch(520, -330, -32, 84)
    r.arch(1000, -300, 90, 84, bars=True)
    r.arch(1560, -420, -57, 104)
    r.arch(1790, -20, 440, 110)
    r.arch(1960, -470, -70, 110)
    r.arcade((100, 540, 860, 1180, 1620), -330, 460)
    r.arcade((1620, 2040, 2340), -330, 460, ends=(2620,))
    r.cell(2290, 460, open_door=True)
    r.drain(740, 330, 30)
    for x, top, length, dead in ((750, -600, 300, False), (1180, -600, 180, True)):
        r.cage(x, top, length, dead)
    for x, length in ((-300, 200), (820, 210), (1420, 240), (2140, 160)):
        r.chain(x, -600, length)
    for x, y in ((-1150, 330), (800, 250), (1900, 330)):
        r.shackles(x, y)
    for x, y in ((-1540, 300), (-1100, 260), (-390, 300), (540, 300), (1180, 300), (1620, 300), (2040, -250), (2260, -250)):
        r.lamp(x, y)
    return r.finish(460, 560)


def ferry():
    """R2: the moorings and the Ferry Hall."""
    r = Room("ferry", -1680, -520, 1660, 940, 5)
    r.arch(-1190, 40, 690, 150)
    r.arch(-800, -120, 690, 190)
    r.arch(-380, 40, 690, 150)
    r.arcade((-1390, -1010, -590, -190), -60, 860, 220, ends=(-1700, -10))
    r.arch(184, 40, 300, 130)
    for x in (610, 830, 1050):
        r.arch(x, -190, 240, 84)
    r.arch(590, 340, 690, 82, bars=True)
    r.arch(1070, 340, 690, 92)
    r.arch(1300, 330, 690, 60, bars=True)
    r.arcade((-10, 460, 720, 940, 1180, 1470), -250, 700, 130, ends=(1680,))
    for x, y in ((-1390, 540), (-1010, 540), (-590, 500), (-10, 560), (480, 560), (940, 400), (1200, 400), (1262, -140), (720, 400), (720, 60), (1160, 60)):
        r.lamp(x, y)
    for x in (110, 1310):
        r.banner(x, -260, TEAL_CLOTH)
    for x, length in ((-1290, 200), (-690, 180), (1440, 150)):
        r.chain(x, -520, length)
    r.cage(-1100, -520, 330)
    r.cage(-280, -520, 240, False)
    return r.finish(700, 660)


def workshop():
    """R3: the storm drain and the workshop passage."""
    r = Room("workshop", -1400, -400, 1980, 880, 9)
    r.arch(-830, -210, 270, 130)
    r.arch(-480, -260, 370, 150)
    r.arch(-160, -160, 260, 90, bars=True)
    r.arcade((-1010, -660, -300, -30), -160, 540, 170, ends=(-1420, 150))
    for x, half, barred in ((320, 110, False), (720, 140, False), (1270, 130, False), (1610, 90, True)):
        r.arch(x, -170, 372, half, barred)
    r.arcade((150, 500, 940, 1100, 1450, 1770), -90, 391, 170, ends=(2000,))
    r.cell(-1290, 374, 54, 130)
    r.drain(-800, 330, 28)
    r.drain(-180, 330, 28)
    for x, y in ((-1010, 220), (-300, 200), (500, 250), (940, 250), (1450, 250)):
        r.lamp(x, y)
    for x, length in ((-900, 160), (420, 160), (1160, 170)):
        r.chain(x, -400, length)
    r.cage(1010, -400, 200)
    # the flooded workshop under the walkway
    r.wall.shade(r.x(16), r.y(391), r.x(1024), r.y(702), 0.72)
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
    r.lamp(640, 480)
    r.lamp(160, 520)
    # the tide basin's stone wall, with its painted depth gauge
    r.wall.shade(r.x(1040), r.y(391), r.x(1492), r.y(702), 0.6)
    fill(c, box(r.x(1462), r.y(396), 5, 142), (170, 156, 128))
    for y in range(402, 680, 26):
        fill(c, box(r.x(1462), r.y(y), 3, 2), (52, 46, 42))
    for y in (402, 584):
        fill(c, box(r.x(1454), r.y(y), 12, 2), (168, 68, 58))
    return r.finish(680, 560)


def market():
    """R4: the smugglers' quay and the drowned market hall."""
    r = Room("market", -1080, -420, 4980, 700, 11)
    c = r.c
    r.arch(-690, -150, 400, 130)
    r.arch(-275, -240, 400, 150)
    r.arch(45, -60, 400, 56, bars=True)
    r.arcade((-870, -490, -60, 150), -150, 580, 170, ends=(-1100,))
    r.arch(350, -170, 400, 140)
    r.arch(676, -120, 400, 66, bars=True)
    r.arch(1330, -300, 30, 170)
    r.arch(1330, 280, 400, 120)
    r.arch(1780, -170, 400, 84)
    r.arch(2120, -260, 400, 168)
    r.arch(2820, -240, 400, 180)
    r.arcade((150, 560, 1140, 1660, 1900, 2380, 2500), -190, 405, 150)
    r.arcade((2500, 3060), -190, 405, 170, ends=(3130,))
    # the toll hall behind the Floodgate: three great windows over the harbour
    for x in (3760, 4100, 4440):
        r.arch(x, -300, 330, 110)
    r.arcade((3590, 3930, 4270, 4610), -150, 405, 200, ends=(3380, 4820))
    r.cell(1466, 405, 50, 110, True)
    r.wall.shade(r.x(1152), r.y(80), r.x(1604), r.y(252), 0.45)
    # the cashier's booth: a dark barred recess behind the sigil
    fill(c, box(r.x(780), r.y(34), 178, 92), r.t["dark"][1])
    for x in range(r.x(806), r.x(1045), 12):
        fill(c, box(x, r.y(36), 2, 60), IRON[2])
    fill(c, box(r.x(780), r.y(30), 178, 4), r.t["stone"])
    # the pit behind the tide basin
    fill(c, box(r.x(1152), r.y(80), 226, 86), r.t["dark"][0])
    for y in range(r.y(96), r.y(250), 14):
        fill(c, box(r.x(1152), y, 226, 1), r.t["dark"][1])
    for x, y in ((-870, 170), (-490, 170), (-60, 170), (150, 200), (560, 160), (1090, 300), (1660, 200), (1900, 200), (2380, 0), (3060, 170),
                 (3370, 310), (3590, 150), (3930, 150), (4270, 150), (4610, 150)):
        r.lamp(x, y)
    for x in (560, 1900, 2380):
        r.banner(x, -170 if x < 2000 else -210)
    for x in (3500, 4700):
        r.banner(x, -110)
    for x, length in ((250, 160), (1020, 150), (1520, 130), (3000, 190)):
        r.chain(x, -420, length)
    r.cage(1100, -420, 130, False)
    return r.finish(405, 330)


def archive():
    """R5: the stair down, and the lower stacks above a drowned catalogue."""
    r = Room("archive", -1120, -400, 2520, 860, 57)
    r.arch(-790, -290, 60, 104)
    r.arch(-430, -260, 140, 130, bars=True)
    r.arch(-110, -160, 300, 100)
    r.arcade((-980, -610, -250, 42), -230, 400, 130, ends=(-1140,))
    for x, top, bottom, half in ((400, -200, 352, 110), (1190, -240, 440, 118), (1790, -200, 380, 96), (2140, -330, 40, 150)):
        r.arch(x, top, bottom, half, x == 1790)
    r.arcade((42, 548, 1028, 1360, 1640, 1940, 2320), -170, 726, 150, ends=(2540,))
    for x, floor in ((-900, 66), (-540, 146)):
        r.wall.shackles(r.x(x), r.y(floor - 130), 26)
    r.drain(1640, 610, 26)
    r.cage(-700, -400, 190)
    r.cage(880, -400, 170)
    r.cage(2000, -400, 160, False)
    for x, length in ((250, 170), (700, 130), (2230, 150)):
        r.chain(x, -400, length)
    for x in (1110, 1872):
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
    for x, y in ((-936, -90), (-610, -10), (-250, 130), (250, 110), (607, 182), (1060, 182), (1938, 208), (2276, 190)):
        r.lamp(x, y)
    return r.finish(462, 513)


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


ROOMS = pathlib.Path("sprite/rooms")
# Names on the command line paint only those rooms; rooms do not depend on each other.
WANTED = sys.argv[1:]
for index, (name, build) in enumerate({"cellar": cellar, "ferry": ferry, "workshop": workshop,
                                       "market": market, "archive": archive}.items()):
    if WANTED and name not in WANTED:
        continue
    wall, relief = build()
    wall.save(ROOMS / (name + ".png"), optimize=True)
    relief.save(ROOMS / (name + "_n.png"), optimize=True)
    body, height = paint.stone_tile(THEMES[name]["stone"], index)
    paint.to_image(body, np.ones(height.shape)).save(ROOMS / (name + "_body.png"))
    # wrapped, so the relief tiles as well as the stone does
    paint.normals(np.tile(height, (3, 3))).crop((64, 64, 128, 128)).save(ROOMS / (name + "_body_n.png"))
    cap = paint.stone_cap(THEMES[name]["stone"], THEMES[name]["edge"], index)
    paint.to_image(cap, np.ones(cap.shape[:2])).save(ROOMS / (name + "_cap.png"))

if WANTED:
    sys.exit()
paint.harbour().save(ROOMS / "harbour.png", optimize=True)
paint.undercroft().save(ROOMS / "undercroft.png", optimize=True)
paint.beam().save(ROOMS / "beam.png", optimize=True)
paint.soft().save(ROOMS / "soft.png", optimize=True)

pieces = {
    "door_leaf": door_leaf(),
    "door_frame": door_frame(),
    "lantern_lit": lantern(True),
    "lantern_dark": lantern(False),
}
for name, canvas in pieces.items():
    save("sprite/rooms/%s.png" % name, canvas.w, canvas.h, canvas.px)
