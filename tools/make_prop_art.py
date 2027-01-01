"""Draws every prop in sprite/props/: chests, lamps, crates, machines, boats and platforms.
Run from the project root: python tools/make_prop_art.py

One art pixel is two world units, as in sprite/rooms/. Light falls from the upper left and
every prop carries the hero's dark outline, so what can be used stands off the wall.
"""
import math, pathlib, random

import numpy as np
from PIL import Image

OUT = pathlib.Path("sprite/props")
INK = (11, 10, 18)
# Five tones each, dark to light. Shadows lean violet and lights lean yellow.
WOOD = ((40, 25, 30), (68, 43, 39), (101, 66, 48), (137, 94, 61), (180, 133, 85))
OLD = ((33, 27, 34), (54, 44, 47), (80, 65, 60), (110, 91, 78), (150, 127, 103))
IRON = ((21, 23, 34), (38, 43, 58), (62, 71, 88), (96, 108, 124), (150, 164, 174))
BRASS = ((62, 38, 32), (104, 68, 40), (156, 109, 52), (209, 160, 78), (250, 217, 140))
STONE = ((32, 34, 46), (53, 57, 73), (80, 87, 104), (113, 121, 136), (160, 168, 176))
RED = ((44, 18, 32), (76, 26, 42), (114, 40, 52), (152, 62, 62), (194, 98, 82))
TEAL = ((14, 34, 44), (22, 58, 68), (38, 92, 98), (70, 136, 134), (128, 196, 184))
ROPE = ((58, 42, 38), (96, 72, 54), (138, 108, 76), (182, 150, 104), (216, 190, 142))
PAPER = ((110, 84, 62), (166, 138, 98), (212, 188, 140), (236, 220, 178), (252, 244, 214))
FIRE = ((150, 52, 30), (228, 104, 38), (255, 166, 62), (255, 216, 120), (255, 248, 206))
STRAW = ((74, 52, 38), (118, 86, 50), (164, 126, 68), (204, 166, 92), (234, 206, 134))
GEMS = {"dark": ((26, 22, 34), (44, 38, 52), (62, 54, 70), (84, 76, 92), (112, 104, 118)),
        "lit": ((18, 74, 70), (38, 130, 112), (92, 200, 160), (164, 240, 200), (236, 255, 240))}


class Art:
    def __init__(self, w, h, seed=1):
        self.w, self.h = w, h
        self.px = np.zeros((h, w, 4), np.uint8)
        self.rng = random.Random(seed)

    def dot(self, x, y, colour):
        x, y = int(x), int(y)
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[y, x] = (*colour, 255)

    def box(self, x, y, w, h, colour):
        for j in range(int(y), int(y + h)):
            for i in range(int(x), int(x + w)):
                self.dot(i, j, colour)

    def line(self, x0, y0, x1, y1, colour, width=1):
        steps = int(max(abs(x1 - x0), abs(y1 - y0))) or 1
        for i in range(steps + 1):
            x, y = x0 + (x1 - x0) * i / steps, y0 + (y1 - y0) * i / steps
            self.box(round(x - (width - 1) / 2), round(y - (width - 1) / 2), width, width, colour)

    def clear(self, x, y, w, h):
        self.px[int(y):int(y + h), int(x):int(x + w)] = 0

    # ---- materials
    def plank(self, x, y, w, h, t, tone=2):
        """A sawn board, its grain along the longer side."""
        self.box(x, y, w, h, t[tone])
        long = w >= h
        for _ in range(max(1, w * h // 34)):
            run = self.rng.randint(3, max(4, (w if long else h) // 2))
            if long:
                i, j = self.rng.randint(x, x + w - 1), self.rng.randint(y + 1, max(y + 1, y + h - 2))
                self.box(i, j, min(run, x + w - i), 1, t[tone - 1])
            else:
                i, j = self.rng.randint(x + 1, max(x + 1, x + w - 2)), self.rng.randint(y, y + h - 1)
                self.box(i, j, 1, min(run, y + h - j), t[tone - 1])
        self.box(x, y, w, 1, t[min(4, tone + 1)])
        if not long:
            self.box(x, y, 1, h, t[min(4, tone + 1)])
        self.box(x, y + h - 1, w, 1, t[tone - 2 if tone > 1 else 0])
        self.box(x + w - 1, y, 1, h, t[tone - 1])

    def metal(self, x, y, w, h, t=IRON, rivets=()):
        self.box(x, y, w, h, t[2])
        self.box(x, y, w, 1, t[3])
        self.box(x, y, 1, h, t[3])
        if h > 1:
            self.box(x, y + h - 1, w, 1, t[1])
        if w > 1:
            self.box(x + w - 1, y, 1, h, t[1])
        for i, j in rivets:
            self.dot(x + i, y + j, t[4])
            self.dot(x + i, y + j + 1, t[0])

    def ball(self, cx, cy, rx, ry, t, clip=None):
        """A round thing, shaded in steps from the upper left."""
        for y in range(int(cy - ry), int(cy + ry) + 2):
            for x in range(int(cx - rx), int(cx + rx) + 2):
                u, v = (x - cx) / rx, (y - cy) / ry
                if u * u + v * v > 1 or (clip and not clip(x, y)):
                    continue
                lit = -u * 0.55 - v * 0.7 + 0.45 * math.sqrt(max(0, 1 - u * u - v * v))
                lit += ((x + y) % 2) * 0.09
                self.dot(x, y, t[max(0, min(4, int(1.7 + lit * 2.4)))])

    def ring(self, cx, cy, r, width, t):
        for y in range(int(cy - r) - 1, int(cy + r) + 2):
            for x in range(int(cx - r) - 1, int(cx + r) + 2):
                d = math.hypot(x - cx, y - cy)
                if r - width < d <= r:
                    lit = (-(x - cx) - (y - cy)) / (r * 1.5)
                    inner = d < r - width + 1
                    self.dot(x, y, t[max(0, min(4, int(2.4 + lit * 1.6 - inner)))])

    def stone(self, x, y, w, h, tone=2):
        t = STONE
        self.box(x, y, w, h, t[tone])
        for _ in range(max(1, w * h // 26)):
            self.box(self.rng.randint(x, x + w - 1), self.rng.randint(y, y + h - 1), 2, 1, t[tone - 1])
        self.box(x, y, w, 1, t[min(4, tone + 2)])
        self.box(x, y + 1, 1, h - 1, t[min(4, tone + 1)])
        self.box(x + w - 1, y, 1, h, t[tone - 1])
        self.box(x, y + h - 1, w, 1, t[tone - 2])

    def flame(self, cx, base, height, lean=0):
        for i in range(height):
            k = i / height
            half = (height * 0.36) * math.sin(min(1, (k + 0.18) * 1.25) * math.pi * 0.86) * (1.05 - k * 0.5)
            shift = lean * k * k
            for x in range(int(round(cx + shift - half)), int(round(cx + shift + half)) + 1):
                d = abs(x - cx - shift) / max(0.6, half)
                heat = 4 - int(d * 2.2 + k * 2.6)
                self.dot(x, base - i, FIRE[max(1, heat)])

    def rope(self, x0, y0, x1, y1, sag=0):
        n = int(max(abs(x1 - x0), abs(y1 - y0)))
        for i in range(n + 1):
            k = i / max(1, n)
            x, y = x0 + (x1 - x0) * k, y0 + (y1 - y0) * k + sag * 4 * k * (1 - k)
            self.dot(round(x), round(y), ROPE[3] if i % 3 else ROPE[1])
            self.dot(round(x), round(y) + 1, ROPE[1])

    # ---- finishing
    def outline(self, colour=INK):
        a = self.px[..., 3] > 0
        near = np.zeros_like(a)
        near[1:] |= a[:-1]; near[:-1] |= a[1:]; near[:, 1:] |= a[:, :-1]; near[:, :-1] |= a[:, 1:]
        self.px[near & ~a] = (*colour, 255)
        return self

    def put(self, other, x, y):
        a = other.px[..., 3] > 0
        ys, xs = np.nonzero(a)
        for j, i in zip(ys, xs):
            if 0 <= y + j < self.h and 0 <= x + i < self.w:
                self.px[y + j, x + i] = other.px[j, i]
        return self

    def save(self, name):
        Image.fromarray(self.px, "RGBA").save(OUT / (name + ".png"))


def sheet(name, frames):
    """Frames side by side, all one size."""
    out = Art(frames[0].w * len(frames), frames[0].h)
    for i, f in enumerate(frames):
        out.put(f, i * f.w, 0)
    out.save(name)


# --------------------------------------------------------------------------- containers

def chest(open_, wood, trim, lock):
    a = Art(36, 32, 4)
    x, w, floor = 3, 30, 31
    if open_:
        # the lid thrown back, its lining dark, and light on the rim
        a.box(x + 1, 6, w - 2, 9, wood[1])
        a.box(x + 2, 8, w - 4, 7, wood[0])
        a.metal(x, 4, w, 3, trim)
        for i in (x + 4, x + w - 7):
            a.metal(i, 5, 3, 10, trim)
        a.box(x + 1, 15, w - 2, 3, (24, 16, 20))
        a.box(x + 5, 16, w - 10, 1, trim[3])
    else:
        for i in range(10):
            inset = max(0, 3 - i) if i < 4 else 0
            a.box(x + inset, 8 + i, w - inset * 2, 1, wood[3 if i < 3 else 2])
        for j in (11, 14):
            a.box(x + 1, j, w - 2, 1, wood[1])
        for i in (x + 4, x + w - 7):
            a.metal(i, 8, 3, 10, trim, ((1, 2), (1, 7)))
        a.metal(x, 16, w, 2, trim)
    a.plank(x, 18, w, 6, wood)
    a.plank(x, 24, w, 6, wood, 2)
    a.box(x, 18, w, 1, wood[0])
    for i in (x, x + w - 3):
        a.metal(i, 18, 3, 12, trim, ((1, 2), (1, 9)))
    a.metal(x, 28, w, 2, trim)
    if not open_:
        a.metal(15, 14, 6, 8, lock, ())
        a.box(17, 17, 2, 3, INK)
    else:
        a.metal(16, 19, 4, 4, lock)
    a.clear(0, floor, 36, 1)
    return a.outline()


def crate(size, seed, braced=True, wood=WOOD):
    a = Art(size, size, seed)
    n = size - 2
    rows = 4 if size > 28 else 3
    step = (n - 4) / rows
    for i in range(rows):
        y = 3 + round(i * step)
        a.plank(3, y, n - 4, round((i + 1) * step) - round(i * step), wood, 2)
    if braced:
        a.line(5, size - 6, size - 6, 5, wood[1], 6)
        a.line(5, size - 6, size - 6, 5, wood[3], 4)
        a.line(4, size - 7, size - 7, 4, wood[4], 1)
    for x in (1, size - 6):
        a.plank(x, 1, 5, n, wood, 3)
    for y in (1, size - 6):
        a.plank(1, y, n, 5, wood, 3)
    for x in (1, size - 7):
        for y in (1, size - 7):
            a.metal(x, y, 6, 6, IRON, ((2, 2),))
    return a.outline()


def barrel():
    a = Art(20, 26, 8)
    for y in range(1, 25):
        bulge = round(2.2 * math.sin((y - 1) / 23 * math.pi))
        x0, x1 = 3 - bulge, 17 + bulge
        for x in range(max(1, x0), min(19, x1)):
            u = (x - 10) / 9
            tone = 3 if -0.75 < u < -0.3 else 2 if u < 0.35 else 1
            a.dot(x, y, WOOD[tone if (x + bulge) % 4 else max(0, tone - 1)])
    for y in (4, 5, 19, 20):
        for x in range(1, 19):
            if a.px[y, x, 3]:
                u = (x - 10) / 9
                a.dot(x, y, IRON[(3 if y in (4, 19) else 2) if u < 0.2 else 1])
    a.box(4, 1, 12, 1, WOOD[4])
    return a.outline()


# --------------------------------------------------------------------------- lights

def checkpoint(lit, f=0):
    """The lamp you come back to: a big caged lantern on a cut stone foot."""
    a = Art(30, 50, 3)
    a.stone(4, 44, 22, 5)
    a.stone(8, 39, 14, 5, 3)
    a.metal(13, 24, 4, 15, IRON)
    a.metal(11, 35, 8, 3, BRASS)
    a.metal(8, 22, 14, 3, BRASS)
    glass = FIRE if lit else ((18, 24, 36), (26, 36, 50), (34, 46, 62), (50, 66, 82), (80, 100, 114))
    a.box(9, 9, 12, 13, glass[1 if lit else 1])
    if lit:
        a.box(10, 10, 10, 11, FIRE[2])
        a.flame(15, 20, 10 + (f % 2), (0, 1.4, -1.2)[f])
    else:
        a.line(10, 18, 15, 11, glass[3])
        a.box(14, 18, 2, 3, IRON[1])
    for x in (8, 14, 21):
        a.metal(x, 9, 1, 13, IRON if not lit else BRASS)
    a.metal(7, 7, 16, 2, BRASS)
    for i in range(4):
        a.box(9 + i * 1.5, 6 - i, 12 - i * 3, 1, BRASS[3 - i // 2])
    a.ring(15, 2, 2, 1, IRON)
    return a.outline()


def brazier(lit, f=0):
    """One of the Keeper's stair lamps: an iron fire bowl on three feet."""
    a = Art(28, 52, 5)
    a.line(14, 40, 6, 50, IRON[1], 2)
    a.line(14, 40, 21, 50, IRON[1], 2)
    a.metal(12, 26, 4, 24, IRON)
    a.metal(10, 38, 8, 3, BRASS)
    a.metal(11, 28, 6, 2, BRASS)
    for i in range(7):
        w = 20 - i * i // 3
        a.box(14 - w // 2, 20 + i, w, 1, IRON[3 if i == 0 else 2 if i < 4 else 1])
    a.metal(3, 18, 22, 2, IRON, ((3, 0), (10, 0), (18, 0)))
    if lit:
        a.box(6, 17, 16, 1, FIRE[1])
        a.flame(14, 17, 14 + (f == 1), (0, 2, -2)[f])
        a.flame(9, 17, 7 + (f == 2), -1)
        a.flame(19, 17, 7 + (f == 0), 1)
    else:
        for x, c in ((6, 1), (9, 2), (12, 1), (15, 2), (18, 1)):
            a.box(x, 16, 3, 2, IRON[c - 1])
        a.dot(11, 16, FIRE[0]); a.dot(16, 16, FIRE[0])
    return a.outline()


# --------------------------------------------------------------------------- machines

def wheel(turn, r=20, t=BRASS):
    """A sluice wheel at one of eight steps of an eighth turn, so its pixels never tilt."""
    n = r * 2 + 10
    a, c = Art(n, n, 2), n / 2 - 0.5
    for i in range(8):
        k = math.tau * i / 8 + math.tau / 8 * turn / 8
        x, y = math.cos(k), math.sin(k)
        a.line(c, c, c + x * (r + 3), c + y * (r + 3), t[1], 3)
        a.line(c - 0.5, c - 0.5, c + x * (r + 3) - 0.5, c + y * (r + 3) - 0.5, t[3], 1)
        a.ball(c + x * (r + 3), c + y * (r + 3), 1.9, 1.9, t)
    a.ring(c, c, r, 4, t)
    a.ball(c, c, r * 0.3, r * 0.3, IRON)
    a.ball(c, c, 2, 2, t)
    return a.outline()


def pedestal():
    a = Art(34, 30, 6)
    a.stone(2, 24, 30, 5)
    a.stone(6, 18, 22, 6, 3)
    a.metal(12, 1, 10, 17, IRON, ((2, 3), (7, 3), (2, 13), (7, 13)))
    a.metal(14, 6, 6, 6, BRASS)
    return a.outline()


def switch(state):
    """A sluice lock on the quay. Its plunger is a separate sprite."""
    a = Art(28, 26, 7)
    a.stone(2, 20, 24, 5)
    a.metal(5, 8, 18, 12, IRON, ((1, 1), (16, 1), (1, 9), (16, 9)))
    a.box(8, 12, 12, 6, INK)
    a.metal(9, 5, 10, 3, BRASS)
    return a.outline()


def lever_base(handle_slot=True):
    a = Art(34, 22, 9)
    a.stone(1, 16, 32, 5)
    a.metal(6, 5, 22, 11, IRON, ((1, 1), (20, 1), (1, 8), (20, 8)))
    a.metal(10, 2, 14, 4, BRASS)
    return a.outline()


def lever_handle():
    """Leaning left; the scene mirrors it for the other position."""
    a = Art(18, 26, 2)
    a.line(14, 24, 5, 6, BRASS[1], 4)
    a.line(13, 24, 4, 6, BRASS[3], 2)
    a.ball(4, 5, 4, 4, RED)
    return a.outline()


def brass_handle():
    a = Art(14, 22, 2)
    a.metal(5, 8, 4, 12, BRASS)
    a.metal(2, 1, 10, 9, BRASS)
    a.box(5, 4, 4, 3, INK)
    return a.outline()


def portcullis(w, h, bars=3, t=IRON, seed=3):
    a = Art(w, h, seed)
    gap = (w - 2) / bars
    for i in range(bars):
        x = 1 + round(gap * i + (gap - 3) / 2)
        a.metal(x, 1, 3, h - 6, t)
        a.box(x, h - 5, 3, 2, t[2]); a.dot(x + 1, h - 3, t[2]); a.dot(x + 1, h - 2, t[1])
    y = 5
    while y < h - 9:
        a.metal(1, y, w - 2, 3, t, tuple((round(gap * i + gap / 2), 1) for i in range(bars)))
        y += 14
    return a.outline()



def winch(turn):
    a = Art(26, 30, 4)
    a.stone(2, 24, 22, 5)
    a.metal(5, 12, 3, 13, IRON)
    a.metal(18, 12, 3, 13, IRON)
    a.plank(8, 13, 10, 8, ROPE, 2)
    for x in (9, 11, 13, 15):
        a.box(x, 13, 1, 8, ROPE[1])
    cx, cy = 13, 15
    for i in range(4):
        k = math.tau / 4 * (i + turn / 4)
        a.line(cx, cy, cx + 10 * math.cos(k), cy + 10 * math.sin(k), IRON[1], 3)
        a.line(cx, cy, cx + 10 * math.cos(k), cy + 10 * math.sin(k), IRON[3], 1)
        a.ball(cx + 10 * math.cos(k), cy + 10 * math.sin(k), 1.8, 1.8, BRASS)
    a.ball(cx, cy, 3, 3, BRASS)
    return a.outline()



def pulley(turn=0):
    a = Art(18, 22, 1)
    a.metal(6, 0, 6, 8, IRON)
    a.ring(8.5, 12.5, 8, 3, WOOD)
    a.line(8.5 - 5 * math.cos(turn), 12.5 - 5 * math.sin(turn), 8.5 + 5 * math.cos(turn), 12.5 + 5 * math.sin(turn), WOOD[2], 2)
    a.ball(8.5, 12.5, 2.6, 2.6, BRASS)
    return a.outline()



def deck(kind, wood=WOOD):
    """A timber deck in three pieces: left end, a middle that repeats, right end. 9 rows tall."""
    w = {"left": 10, "mid": 44, "right": 10}[kind]
    a = Art(w, 11, {"left": 3, "mid": 11, "right": 5}[kind])
    a.plank(0, 0, w, 5, wood, 3)
    a.box(0, 0, w, 1, wood[4])
    a.box(0, 5, w, 1, INK)
    a.plank(0, 6, w, 4, wood, 1)
    if kind == "mid":
        for x in (0, 15, 29):
            a.box(x, 0, 1, 5, wood[1])
            a.dot(x + 2, 2, wood[0]); a.dot(x + 2, 1, wood[4])
        a.box(0, 0, w, 1, (226, 184, 124))
    else:
        x = 0 if kind == "left" else w - 5
        a.metal(x, 0, 5, 10, IRON, ((2, 2), (2, 7)))
        a.box(0, 0, w, 1, (226, 184, 124))
    a.box(0, 10, w, 1, INK)
    side = 0 if kind == "left" else w - 1
    if kind != "mid":
        a.box(side, 0, 1, 11, INK)
    return a


def post():
    """A timber pile, tiling downward."""
    a = Art(10, 32, 3)
    a.plank(1, 0, 8, 32, WOOD, 1)
    a.box(1, 0, 1, 32, WOOD[3]); a.box(2, 0, 1, 32, WOOD[2])
    a.box(7, 0, 2, 32, WOOD[0])
    a.box(0, 0, 1, 32, INK); a.box(9, 0, 1, 32, INK)
    a.box(1, 9, 8, 3, ROPE[1]); a.box(1, 9, 6, 1, ROPE[3]); a.box(1, 11, 8, 1, ROPE[0])
    return a


def post_foot():
    a = Art(18, 8, 3)
    a.stone(1, 1, 16, 7, 2)
    return a.outline()


def brace():
    """A knee brace, from a post's side up to the deck. Mirrored for the other side."""
    a = Art(18, 18, 3)
    a.line(1, 17, 16, 2, WOOD[0], 4)
    a.line(1, 16, 15, 2, WOOD[2], 3)
    a.line(0, 15, 14, 1, WOOD[3], 1)
    return a.outline()


def chain():
    """One link seen flat and one edge on, tiling downward."""
    a = Art(6, 10, 1)
    for y in range(6):
        a.box(1, y, 4, 1, IRON[3] if y == 0 else IRON[2])
        a.dot(1, y, IRON[4 if y < 2 else 3]); a.dot(4, y, IRON[1])
    a.box(2, 2, 2, 2, INK)
    a.box(2, 5, 2, 5, IRON[3]); a.box(3, 5, 1, 5, IRON[1])
    for y in range(10):
        for x in ((0, 5) if y < 6 else (1, 4)):
            a.dot(x, y, INK)
    return a


def hook():
    """The iron eye a chain hangs from."""
    a = Art(16, 14, 1)
    a.metal(1, 1, 14, 5, IRON, ((2, 1), (11, 1)))
    a.ring(7.5, 9, 4, 2, IRON)
    return a.outline()


def rail():
    a = Art(48, 26, 3)
    for x in (2, 40):
        a.plank(x, 2, 6, 24, WOOD, 2)
        a.box(x - 1, 2, 8, 2, WOOD[4])
        a.box(x, 8, 6, 3, ROPE[2]); a.box(x, 10, 6, 1, ROPE[0])
    a.rope(8, 9, 40, 9, 5)
    return a.outline()


def ledge(w=64, stone=STONE):
    """A stone shelf: left end, a middle of 32, right end, with the corbels that carry it."""
    a = Art(w, 24, 5)
    a.stone(1, 0, w - 2, 5, 3)
    a.box(1, 0, w - 2, 1, (214, 224, 220))
    a.box(1, 1, w - 2, 1, STONE[4])
    for x in (16, 27, 38, 48):
        a.box(x, 2, 1, 3, STONE[1])
    a.box(1, 5, w - 2, 1, INK)
    a.stone(3, 6, w - 6, 5, 2)
    for x in (12, 23, 32, 44):
        a.box(x, 6, 1, 5, STONE[0])
    a.box(3, 11, w - 6, 1, INK)
    for x in (5, w - 15):                       # two stepped corbels
        a.stone(x, 12, 10, 4, 2)
        a.stone(x + 1, 16, 8, 3, 1)
        a.box(x + 2, 19, 6, 2, STONE[0])
    a.box(16, 12, 32, 12, (0, 0, 0)); a.clear(16, 12, 32, 12)
    return a.outline()


def stair():
    """One tread of a timber stair, with the string board under it."""
    a = Art(12, 22, 2)
    a.plank(0, 0, 12, 4, WOOD, 3)
    a.box(0, 0, 12, 1, (226, 184, 124))
    a.box(0, 4, 12, 1, INK)
    a.plank(0, 5, 12, 12, WOOD, 1)
    a.box(0, 17, 12, 1, INK)
    a.clear(0, 18, 12, 4)
    return a


# --------------------------------------------------------------------------- the harbour

def boat():
    """The ferry, seen side on: hull, mast, furled sail and a stern lantern."""
    a = Art(120, 108, 7)
    sheer = lambda x: 78 + round(9 * math.sin(max(0, min(1, x / 119)) * math.pi)) - (5 if x > 104 else 0)
    for x in range(3, 117):
        top = sheer(x)
        end = 105 - round(16 * (abs(x - 58) / 58) ** 3.2)
        for y in range(top, end):
            row = (y - top) // 5
            tone = (3, 2, 2, 1, 1, 0)[min(5, row)]
            a.dot(x, y, WOOD[tone if (y - top) % 5 else max(0, tone - 1)])
        a.box(x, top - 2, 1, 2, TEAL[3]); a.dot(x, top, TEAL[1])
    for x in (20, 44, 68, 92):
        a.box(x, sheer(x) + 1, 1, 14, WOOD[0])
    a.plank(56, 6, 5, 76, WOOD, 2)                # mast
    a.plank(24, 20, 68, 4, WOOD, 3)               # yard
    for x in range(27, 90):                       # furled sail
        sag = 5 + round(2.4 * abs(math.sin((x - 27) / 63 * math.pi * 4)))
        for y in range(24, 24 + sag):
            a.dot(x, y, PAPER[3 if y < 26 else 2 if y < 28 else 1])
    for x in (34, 50, 66, 82):
        a.box(x, 20, 2, 11, ROPE[1])
    a.rope(58, 7, 6, 80, 3); a.rope(59, 7, 112, 76, 3)
    a.box(6, 60, 2, 20, WOOD[2])
    a.metal(3, 50, 8, 2, IRON); a.box(4, 52, 6, 8, FIRE[2]); a.box(5, 54, 4, 4, FIRE[4]); a.metal(3, 60, 8, 2, IRON)
    a.plank(74, 70, 20, 14, WOOD, 2)              # a hatch
    a.box(76, 68, 16, 2, WOOD[4])
    for x in range(3, 117):                       # keep the hull in front of it
        pass
    return a.outline()


def raft():
    """R3's float: two casks lashed under a deck."""
    a = Art(104, 20, 4)
    for x in (6, 58):
        for j in range(12):                        # a cask on its side
            a.box(x + abs(j - 6) // 3, 7 + j, 40 - abs(j - 6) // 3 * 2, 1, WOOD[3 if j < 3 else 2 if j < 7 else 1])
        a.box(x + 2, 11, 36, 1, WOOD[1]); a.box(x + 2, 15, 36, 1, WOOD[0])
        for i in (x + 4, x + 18, x + 33):
            a.metal(i, 7, 3, 12, IRON)
    for x in range(1, 103, 17):
        a.plank(x, 1, 17, 7, WOOD, 3)
    a.box(1, 1, 102, 1, (226, 184, 124))
    for x in (14, 47, 85):
        a.box(x, 1, 4, 10, ROPE[2]); a.box(x, 1, 1, 10, ROPE[4]); a.box(x + 3, 1, 1, 10, ROPE[0])
    return a.outline()


def fish_crate():
    """R4's great fish crate; it floats."""
    a = Art(104, 32, 9)
    for i in range(4):
        a.plank(2, 2 + i * 7, 100, 7, WOOD, 2)
        a.box(4, 8 + i * 7, 96, 1, INK)
    for x in (2, 35, 64, 96):
        a.plank(x, 1, 6, 30, WOOD, 3)
    a.plank(1, 1, 102, 5, WOOD, 3)
    a.box(1, 1, 102, 1, (226, 184, 124))
    for x in (18, 80):
        a.metal(x, 1, 5, 30, IRON, ((2, 3), (2, 14), (2, 25)))
    for x in (12, 46, 74):                        # weed and a tail or two
        a.box(x, 20, 3, 8, TEAL[2]); a.box(x + 1, 24, 3, 6, TEAL[1])
    for x, y in ((50, 14), (27, 21), (88, 14)):
        a.box(x, y, 7, 3, STONE[3]); a.box(x, y, 7, 1, STONE[4])
        a.line(x + 7, y + 1, x + 9, y - 1, STONE[3]); a.line(x + 7, y + 1, x + 9, y + 3, STONE[2])
        a.dot(x + 1, y + 1, INK)
    return a.outline()


def lift():
    a = Art(100, 16, 3)
    for x in range(1, 99, 14):
        a.plank(x, 1, 14, 6, WOOD, 3)
    a.box(1, 1, 98, 1, (226, 184, 124))
    a.metal(1, 7, 98, 6, IRON, tuple((i, 2) for i in range(6, 98, 12)))
    for x in (4, 86):
        a.metal(x, 0, 10, 15, BRASS, ((2, 3), (7, 3), (2, 10), (7, 10)))
    return a.outline()


def pallet():
    a = Art(58, 14, 3)
    for x in range(1, 57, 14):
        a.plank(x, 1, 14, 5, WOOD, 3)
    a.box(1, 1, 56, 1, (226, 184, 124))
    a.plank(3, 6, 52, 4, WOOD, 1)
    for x in (4, 26, 46):
        a.plank(x, 9, 8, 4, WOOD, 2)
    for x in (2, 51):
        a.metal(x, 0, 5, 8, IRON, ((2, 2),))
    return a.outline()


def bollard():
    a = Art(18, 18, 2)
    a.metal(4, 4, 10, 13, IRON)
    a.metal(2, 1, 14, 4, IRON)
    for y in (8, 11):
        a.box(3, y, 12, 2, ROPE[3]); a.box(3, y + 1, 12, 1, ROPE[1])
    return a.outline()


def coil():
    a = Art(24, 14, 2)
    for i in range(4):
        y = 11 - i * 3
        a.box(2 + i, y, 20 - i * 2, 2, ROPE[3]); a.box(2 + i, y + 1, 20 - i * 2, 1, ROPE[1])
        for x in range(3 + i, 21 - i, 3):
            a.dot(x, y, ROPE[1])
    a.box(9, 1, 6, 2, INK)
    return a.outline()


def net_rack():
    """A net hung out to dry over a timber frame. It stands on the floor."""
    a = Art(72, 54, 5)
    for x in (4, 62):
        a.plank(x, 4, 5, 49, OLD, 2)
        a.line(x + 2, 40, x - 1 if x < 30 else x + 6, 52, OLD[1], 2)
    a.plank(1, 5, 70, 4, OLD, 3)
    for x in range(9, 63):
        fold = abs(((x - 9) % 18) - 9)
        end = 32 + fold // 2 + (4 if 26 < x < 46 else 0)
        for y in range(9, end):
            if (x + y) % 5 == 0 or (x - y) % 5 == 0:
                a.dot(x, y, ROPE[2 if fold > 4 else 1])
        a.dot(x, end, ROPE[3])
        if (x - 9) % 9 == 4:
            a.ball(x, end + 1, 2, 2, RED)
    for x in range(9, 63, 6):
        a.box(x, 5, 2, 5, ROPE[3])
    return a.outline()


def spikes():
    a = Art(18, 14, 1)
    for x in (1, 6, 11):
        for i in range(10):
            w = 1 + i // 3
            a.box(x + 2 - w // 2, 2 + i, w, 1, IRON[4 if i < 3 else 3])
            a.dot(x + 2 + w // 2, 2 + i, IRON[1])
    a.metal(0, 11, 18, 3, IRON)
    return a.outline()


# --------------------------------------------------------------------------- treasures

def bell():
    """The Diving Bell: a brass helmet with a lit window."""
    a = Art(28, 30, 2)
    a.ball(14, 13, 11, 12, BRASS)
    a.metal(3, 22, 22, 4, BRASS, ((2, 1), (7, 1), (13, 1), (18, 1)))
    a.metal(5, 26, 18, 3, BRASS)
    a.ball(14, 14, 6, 6, IRON)
    a.ball(14, 14, 4.4, 4.4, TEAL)
    a.box(11, 11, 2, 2, (220, 250, 240))
    for x in (12, 16):
        a.box(x, 9, 1, 11, BRASS[1])
    a.metal(11, 0, 6, 3, BRASS)
    return a.outline()


def plinth():
    a = Art(34, 24, 3)
    a.stone(1, 18, 32, 5)
    a.stone(5, 13, 24, 5, 3)
    a.stone(8, 5, 18, 8, 2)
    a.stone(5, 1, 24, 4, 3)
    a.metal(13, 7, 8, 4, BRASS)
    return a.outline()


def sigil():
    a = Art(16, 16, 1)
    a.ball(7.5, 7.5, 6.6, 6.6, BRASS)
    for x in range(3, 13):
        y = 7 + round(1.6 * math.sin(x * 1.25))
        a.dot(x, y, TEAL[4]); a.dot(x, y + 1, TEAL[1])
    return a.outline()


def page():
    a = Art(14, 17, 2)
    a.box(2, 1, 10, 15, PAPER[3])
    a.box(2, 1, 10, 1, PAPER[4]); a.box(11, 2, 1, 14, PAPER[1])
    for y, w in ((4, 7), (6, 6), (8, 7), (10, 4)):
        a.box(4, y, w, 1, PAPER[0])
    a.box(1, 14, 12, 2, PAPER[2]); a.box(1, 15, 12, 1, PAPER[0])
    a.ball(9, 12.5, 1.8, 1.8, RED)
    return a.outline()


def pearl():
    a = Art(18, 18, 1)
    a.ball(8.5, 8.5, 7.5, 7.5, GEMS["lit"])
    a.box(5, 4, 2, 2, (255, 255, 255))
    return a.outline((14, 48, 56))


def dummy():
    a = Art(34, 40, 5)
    a.plank(15, 6, 4, 32, WOOD, 2)
    a.plank(8, 36, 18, 3, WOOD, 2)
    a.plank(2, 15, 30, 3, WOOD, 3)
    a.ball(17, 21, 9, 10, STRAW)
    a.ball(17, 7, 6, 6, STRAW)
    for x in (3, 29):
        for i in range(5):
            a.line(x + 1, 17, x - 2 + i, 21 + i % 2, STRAW[2 + i % 3])
    a.box(9, 25, 17, 2, ROPE[1]); a.box(9, 25, 14, 1, ROPE[3]); a.box(12, 11, 11, 2, ROPE[1])
    a.ring(17, 20, 5, 2, RED); a.ball(17, 20, 1.6, 1.6, RED)
    a.box(14, 6, 2, 2, INK); a.box(19, 6, 2, 2, INK)
    return a.outline()


def tide_stone(lit):
    a = Art(30, 38, 2)
    a.stone(1, 32, 28, 5)
    for y in range(3, 32):
        half = 10 - (3 if y < 5 else 1 if y < 8 else 0)
        a.box(15 - half, y, half * 2, 1, STONE[2])
        a.dot(15 - half, y, STONE[4]); a.box(13 + half, y, 2, 1, STONE[1])
    a.box(8, 3, 14, 1, STONE[4])
    tone = GEMS["lit"] if lit else TEAL
    for row in (11, 17, 23):
        for x in range(8, 22):
            y = row + round(1.7 * math.sin(x * 0.95))
            a.dot(x, y, tone[3]); a.dot(x, y + 1, tone[1])
    return a.outline()



def booth():
    """R2's ticket booth. Its awning and roof are ledges, drawn where the scene has them."""
    a = Art(116, 114, 12)
    for i in range(14):
        a.plank(4 + i * 8, 8, 8, 104, WOOD, 1)
    for x in (2, 54, 108):
        a.plank(x, 6, 7, 107, WOOD, 2)
    a.plank(2, 106, 113, 7, WOOD, 2)
    a.box(14, 58, 36, 30, INK)                     # the window, shutter half down
    for y in range(58, 70, 4):
        a.plank(14, y, 36, 4, OLD, 2)
    for x in range(20, 50, 7):
        a.metal(x, 70, 2, 18, IRON)
    a.plank(10, 88, 44, 5, WOOD, 3)
    a.box(66, 50, 34, 56, WOOD[0])                 # the staff door
    for i in range(4):
        a.plank(67 + i * 8, 51, 8, 55, WOOD, 2)
    a.metal(66, 60, 26, 3, IRON); a.metal(66, 92, 26, 3, IRON); a.ring(94, 78, 3, 1.4, BRASS)
    for y in (18, 27):                             # the name board, its letters worn away
        a.plank(14, y, 86, 9, WOOD, 3)
    for x, w in ((22, 7), (32, 5), (40, 8), (52, 4), (62, 8), (74, 6), (84, 7)):
        a.box(x, 23, w, 2, PAPER[2]); a.box(x, 27, w - 2, 2, PAPER[1]); a.box(x, 23, 2, 8, PAPER[2])
    return a.outline()


def awning():
    """Striped sailcloth on a batten, tiling every 16. Six stripes and two ends."""
    a = Art(80, 20, 3)
    a.plank(0, 0, 80, 4, WOOD, 3)
    a.box(0, 0, 80, 1, (226, 184, 124))
    for x in range(80):
        cloth = RED if (x // 8) % 2 == 0 else PAPER
        drop = 14 + round(3 * math.sin((x % 8 + 0.5) / 8 * math.pi))
        for y in range(4, drop + 2):
            shade = 3 if y < 7 else 2 if y < 13 else 1
            a.dot(x, y, cloth[shade if x % 8 != 7 else shade - 1])
    return a.outline()


def shingles():
    """The booth's roof, tiling every 24."""
    a = Art(72, 16, 3)
    a.plank(0, 0, 72, 3, WOOD, 3)
    a.box(0, 0, 72, 1, (226, 184, 124))
    for row in range(3):
        for i in range(-1, 10):
            x = i * 8 + (row % 2) * 4
            a.box(x, 3 + row * 4, 7, 5, STONE[2 - row // 2]); a.box(x, 3 + row * 4, 7, 1, STONE[3])
            a.box(x + 7, 3 + row * 4, 1, 5, STONE[0])
    return a.outline()


def gate_arch():
    """R2's barred water gate to the conduit: the tunnel, and the grille as a second frame."""
    frames = []
    for barred in (False, True):
        a = Art(52, 64, 4)
        for y in range(1, 64):
            half = 22 if y > 24 else round(22 * math.sin(max(0.05, (y - 1) / 23) * math.pi / 2) ** 0.8)
            if not barred:
                a.box(26 - half - 3, y, half * 2 + 6, 1, STONE[2 if (y // 7) % 2 else 1])
                a.dot(26 - half - 3, y, STONE[4])
                a.box(26 - half, y, half * 2, 1, (8 + y // 6, 16 + y // 4, 24 + y // 3))
        if barred:
            for x in range(6, 48, 7):
                top = 1 + round(23 * (1 - math.sqrt(max(0, 1 - ((x - 24.5) / 23) ** 2))))
                a.metal(x, top, 3, 63 - top, IRON)
            for y in (20, 40, 56):
                a.metal(4, y, 44, 3, IRON, tuple((i, 1) for i in range(3, 44, 7)))
            a.metal(18, 32, 16, 14, BRASS, ((2, 2), (12, 2), (2, 10), (12, 10)))
            a.box(24, 36, 4, 5, INK)
            a.outline()
        frames.append(a)
    sheet("water_gate", frames)


def tower_post():
    a = Art(12, 32, 8)
    a.plank(1, 0, 10, 32, WOOD, 2)
    a.box(1, 0, 1, 32, WOOD[4]); a.box(9, 0, 2, 32, WOOD[0])
    a.metal(0, 13, 12, 5, IRON, ((2, 2), (9, 2)))
    a.box(0, 0, 1, 13, INK); a.box(11, 0, 1, 13, INK); a.box(0, 18, 1, 14, INK); a.box(11, 18, 1, 14, INK)
    return a


def beam_piece():
    """A squared timber beam, tiling every 48."""
    a = Art(48, 13, 6)
    a.plank(0, 0, 48, 4, WOOD, 3)
    a.box(0, 0, 48, 1, (226, 184, 124))
    a.plank(0, 4, 48, 8, WOOD, 2)
    a.metal(20, 0, 7, 12, IRON, ((3, 2), (3, 8)))
    a.box(0, 12, 48, 1, INK)
    return a


def shelf_bracket():
    a = Art(58, 26, 3)
    a.plank(1, 0, 56, 5, WOOD, 3); a.box(1, 0, 56, 1, (226, 184, 124))
    a.plank(4, 5, 50, 3, WOOD, 1)
    for x, s in ((6, 1), (51, -1)):
        for i in range(15):
            a.metal(x + s * (i * i // 28), 8 + i, 3, 2, BRASS)
    return a.outline()


def grate():
    """The iron floor grate over R1's flooded shaft."""
    a = Art(102, 18, 1)
    a.metal(0, 0, 102, 4, IRON, tuple((x, 1) for x in range(5, 100, 13)))
    for x in range(3, 100, 8):
        a.metal(x, 4, 3, 10, IRON)
    a.metal(0, 13, 102, 3, IRON)
    return a.outline()


def rope_tile():
    a = Art(4, 12, 1)
    for y in range(12):
        a.dot(1, y, ROPE[4 if y % 4 < 2 else 2]); a.dot(2, y, ROPE[2 if y % 4 < 2 else 1])
        a.dot(0, y, INK); a.dot(3, y, INK)
    return a


def voussoirs(a, cx, cy, r0, r1, stones, turn=math.pi, start=math.pi):
    """Cut stones around an arch, each lit from the upper left."""
    for y in range(a.h):
        for x in range(a.w):
            d, k = math.hypot(x - cx, y - cy), math.atan2(y - cy, x - cx) % math.tau
            if not (r0 <= d <= r1 and start <= k <= start + turn and y <= cy):
                continue
            part = (k - start) / turn * stones
            edge = min(part % 1, 1 - part % 1) * turn / stones * d
            tone = 2 + (int(part) % 2) * (d > r0 + 2)
            if edge < 0.8:
                tone = 0
            elif d > r1 - 1.2:
                tone = 4
            elif d < r0 + 1.2:
                tone = 1
            a.dot(x, y, STONE[min(4, tone)])


def column(a, x, top, bottom, half=7):
    for y in range(top, bottom):
        for i in range(-half, half + 1):
            tone = 3 if -half < i < -half // 3 else 2 if i < half // 3 else 1
            a.dot(x + i, y, STONE[tone if y % 13 else max(0, tone - 1)])
    a.stone(x - half - 3, top - 5, half * 2 + 7, 6, 3)
    a.stone(x - half - 3, bottom - 14, half * 2 + 7, 14, 2)


def alcove():
    """R5: the niche the Diving Bell stands in."""
    a = Art(204, 212, 5)
    for y in range(4, 212):
        for x in range(14, 190):
            if y > 94 or math.hypot(x - 101.5, y - 94) < 80:
                deep = 6 + (y // 11 % 2) + ((x + y // 11 * 9) % 24 == 0) * -3 + (y % 11 == 0) * -3
                a.dot(x, y, (deep + 4, deep + 9, deep + 14))
    voussoirs(a, 101.5, 94, 79, 94, 15)
    column(a, 16, 96, 211); column(a, 187, 96, 211)
    a.stone(94, 0, 16, 20, 3); a.metal(98, 5, 8, 8, BRASS)
    return a.outline()


def counterweight():
    """R5: the iron-bound stone that hangs over the pool."""
    a = Art(80, 160, 6)
    for row in range(11):
        y = 14 + row * 12
        for x in range(-1 - row % 2 * 10, 80, 20):
            a.stone(max(0, x), y, min(80, x + 20) - max(0, x), 12, 2)
    for x in (2, 66):
        a.metal(x, 0, 12, 160, IRON, tuple((5, y) for y in range(26, 150, 14)))
    for y in (0, 146):
        a.metal(0, y, 80, 14, IRON, tuple((x, 6) for x in range(22, 62, 9)))
        for x in (0, 66):
            a.metal(x, y, 14, 14, BRASS, ((2, 2), (10, 2), (2, 10), (10, 10)))
    a.box(0, 0, 80, 1, (214, 224, 220))
    a.box(0, 158, 80, 2, GEMS["lit"][2])
    voussoirs(a, 39.5, 56, 14, 21, 7)
    for y in range(42, 98):
        for x in range(26, 54):
            if y >= 56 or math.hypot(x - 39.5, y - 56) < 14:
                a.dot(x, y, FIRE[2 if (y // 6 + x // 6) % 2 else 1])
    a.box(36, 58, 8, 26, FIRE[3])
    for y in range(57, 98, 8):
        a.stone(19, y, 7, 8, 2); a.stone(54, y, 7, 8, 2)
    for x in (32, 46):
        a.metal(x, 44, 2, 54, IRON)
    for y in (56, 76):
        a.metal(26, y, 28, 2, IRON)
    a.stone(16, 97, 48, 5, 3)
    return a.outline()


def vault():
    """R5: the ribbed niche over the last chest, with the socket the pearl sits in."""
    a = Art(170, 148, 7)
    for y in range(8, 148):
        for x in range(20, 150):
            if y > 80 or math.hypot(x - 84.5, y - 80) < 66:
                deep = 5 + (y % 12 == 0) * -3 + ((x + y // 12 * 8) % 26 == 0) * -3
                a.dot(x, y, (deep + 3, deep + 8, deep + 14))
    voussoirs(a, 84.5, 80, 63, 76, 13)
    a.ring(84.5, 80, 61, 2, BRASS)
    a.clear(20, 81, 0, 0)
    for y in range(81, 146):
        for x in range(23, 147):
            deep = 5 + (y % 12 == 0) * -3 + ((x + y // 12 * 8) % 26 == 0) * -3
            a.dot(x, y, (deep + 3, deep + 8, deep + 14))
    column(a, 16, 82, 147); column(a, 153, 82, 147)
    a.stone(77, 0, 16, 18, 3)
    a.ring(84.5, 42, 14, 4, BRASS)
    for i in range(8):
        k = math.tau * i / 8
        a.ball(84.5 + 17 * math.cos(k), 42 + 17 * math.sin(k), 1.6, 1.6, BRASS)
    return a.outline()


OUT.mkdir(parents=True, exist_ok=True)
for name, wood, trim, lock in (("chest", WOOD, IRON, BRASS), ("chest_brass", RED, BRASS, IRON), ("chest_tide", TEAL, BRASS, BRASS)):
    sheet(name, [chest(False, wood, trim, lock), chest(True, wood, trim, lock)])
sheet("checkpoint_lamp", [checkpoint(False)] + [checkpoint(True, f) for f in range(3)])
sheet("brazier", [brazier(False)] + [brazier(True, f) for f in range(3)])
sheet("wheel", [wheel(t) for t in range(8)])
sheet("wheel_iron", [wheel(t, 12, IRON) for t in range(8)])
sheet("winch", [winch(t) for t in range(4)])
sheet("tide_stone", [tide_stone(False), tide_stone(True)])
crate(36, 3).save("crate")
crate(32, 9, False).save("crate_plain")
crate(24, 5).save("crate_small")
plunger = Art(14, 10, 1); plunger.metal(1, 1, 12, 4, GEMS["dark"][1:] + (GEMS["dark"][4],)); plunger.metal(4, 5, 6, 5, IRON); plunger.outline().save("switch_plunger")
bulb = Art(12, 6, 1); bulb.box(0, 0, 12, 6, (200, 200, 200)); bulb.box(1, 1, 7, 2, (255, 255, 255)); bulb.box(0, 5, 12, 1, (130, 130, 130)); bulb.save("switch_bulb")
portcullis(22, 82, 3).save("portcullis")
portcullis(14, 92, 2, BRASS).save("booth_gate")
for name, made in {
    "barrel": barrel(), "pedestal": pedestal(), "switch": switch(0), "lever_base": lever_base(), "lever_handle": lever_handle(),
    "brass_handle": brass_handle(), "pulley": pulley(), 
    "deck_left": deck("left"), "deck_mid": deck("mid"), "deck_right": deck("right"), "post": post(), "post_foot": post_foot(),
    "brace": brace(), "chain": chain(), "hook": hook(), "rail": rail(), "ledge": ledge(), "stair": stair(), "boat": boat(),
    "raft": raft(), "fish_crate": fish_crate(), "lift": lift(), "pallet": pallet(), "bollard": bollard(), "coil": coil(),
    "net_rack": net_rack(), "spikes": spikes(), "bell": bell(), "plinth": plinth(), "sigil": sigil(), "page": page(),
    "pearl": pearl(), "dummy": dummy(), "booth": booth(), "awning": awning(), "shingles": shingles(),
    "tower_post": tower_post(), "beam": beam_piece(), "alcove": alcove(), "counterweight": counterweight(), "vault": vault(), "shelf": shelf_bracket(), "rope": rope_tile(), "grate": grate(),
}.items():
    made.save(name)
gate_arch()
