"""Draws the Tollkeeper and everything it fights with, in sprite/enemies/. Run from the project
root: python tools/make_boss_art.py [preview.png]

The warden is a jointed figure: a pose says where its hips, hands and feet are, the joints are
solved, and a clip eases between poses. One row of tollkeeper.png is one clip, in the order of
CLIPS, which scripts/enemies/tollkeeper.gd repeats. tollkeeper_glow.png holds only what burns,
to be drawn unlit over it. One art pixel is two world units and light falls from the upper left.
"""
import math, pathlib, sys

import numpy as np
from PIL import Image

OUT = pathlib.Path("sprite/enemies")
W, H, OX, OY, COLS = 256, 192, 112, 186, 8
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 - 0.47
INK = (9, 8, 15)
# Six tones each, dark to light. Shadows lean violet and lights lean yellow.
ARMOUR = ((24, 30, 48), (36, 50, 68), (52, 74, 90), (76, 104, 114), (112, 142, 142), (166, 188, 172))
IRON = ((20, 22, 34), (34, 39, 54), (54, 62, 80), (84, 95, 113), (126, 139, 152), (182, 192, 194))
BRASS = ((52, 31, 34), (88, 55, 40), (134, 89, 48), (184, 133, 62), (228, 185, 98), (254, 230, 160))
CLOTH = ((14, 14, 28), (22, 24, 44), (34, 38, 64), (49, 56, 86), (68, 78, 108), (94, 106, 132))
WEED = ((16, 36, 34), (26, 56, 42), (42, 82, 52), (66, 112, 62), (100, 146, 76), (142, 178, 96))
BONE = ((74, 62, 66), (112, 97, 90), (152, 136, 116), (190, 174, 146), (222, 209, 178), (244, 236, 208))
FIRE = ((128, 38, 26), (196, 70, 28), (244, 118, 40), (255, 170, 66), (255, 222, 130), (255, 250, 214))
GHOST = ((18, 70, 86), (30, 116, 130), (60, 176, 182), (124, 226, 216), (196, 250, 236), (246, 255, 250))
FOAM = ((30, 74, 104), (54, 116, 144), (96, 166, 184), (150, 208, 212), (206, 240, 232), (250, 255, 250))
HOLE = ((8, 8, 14),) * 6
LIGHT = np.array((-0.5, -0.66, 0.56))


def far(ramp):
    """The same stuff on the side away from the light."""
    return tuple(tuple(int(c * 0.62 + d * 0.38) for c, d in zip(tone, (16, 20, 36))) for tone in ramp)


class Frame:
    def __init__(self, w=W, h=H, ox=OX, oy=OY):
        self.w, self.h, self.ox, self.oy = w, h, ox, oy
        self.px, self.glow = np.zeros((h, w, 4), np.uint8), np.zeros((h, w, 4), np.uint8)
        yy, xx = np.mgrid[0:h, 0:w]
        self.x, self.y = xx - ox + 0.5, yy - oy + 0.5
        self.dither = np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w]

    def lay(self, mask, shade, ramp, ink=True, burn=False):
        """Fills a mask from a ramp by its shade, 0 to 1, inside a dark outline."""
        if ink:
            edge = mask.copy()
            edge[1:] |= mask[:-1]; edge[:-1] |= mask[1:]; edge[:, 1:] |= mask[:, :-1]; edge[:, :-1] |= mask[:, 1:]
            self.px[edge & ~mask] = (*INK, 255)
            self.glow[edge & ~mask] = 0
        tone = np.clip((np.broadcast_to(shade, mask.shape) * 6 + self.dither * 0.7).astype(int), 0, 5)
        colour = np.array(ramp, np.uint8)[tone]
        self.px[mask, :3], self.px[mask, 3] = colour[mask], 255
        if burn:
            self.glow[mask, :3], self.glow[mask, 3] = colour[mask], 255
        else:
            self.glow[mask] = 0

    def ball(self, at, rx, ry, ramp, turn=0.0, **kw):
        dx, dy = self.x - at[0], self.y - at[1]
        c, s = math.cos(math.radians(turn)), math.sin(math.radians(turn))
        u, v = (dx * c + dy * s) / rx, (-dx * s + dy * c) / ry
        d = u * u + v * v
        nz = np.sqrt(np.clip(1 - d, 0, 1))
        nx, ny = u * c - v * s, u * s + v * c
        self.lay(d <= 1, 0.2 + 0.72 * np.clip(nx * LIGHT[0] + ny * LIGHT[1] + nz * LIGHT[2], 0, 1), ramp, **kw)

    def limb(self, a, b, ra, rb, ramp, **kw):
        ax, ay, bx, by = *a, *b
        length = math.hypot(bx - ax, by - ay) or 1.0
        ux, uy = (bx - ax) / length, (by - ay) / length
        along = np.clip((self.x - ax) * ux + (self.y - ay) * uy, 0, length)
        px, py = self.x - ax - ux * along, self.y - ay - uy * along
        r = ra + (rb - ra) * along / length
        d = np.hypot(px, py)
        nx, ny = px / r, py / r
        nz = np.sqrt(np.clip(1 - nx ** 2 - ny ** 2, 0, 1))
        self.lay(d <= r, 0.2 + 0.72 * np.clip(nx * LIGHT[0] + ny * LIGHT[1] + nz * LIGHT[2], 0, 1), ramp, **kw)

    def inside(self, points):
        mask = np.zeros((self.h, self.w), bool)
        for i, (ax, ay) in enumerate(points):
            bx, by = points[i - 1]
            if ay == by:
                continue
            cross = ((ay > self.y) != (by > self.y)) & (self.x < (bx - ax) * (self.y - ay) / (by - ay) + ax)
            mask ^= cross
        return mask

    def plate(self, points, ramp, base=0.55, **kw):
        """A flat piece with a lit upper-left bevel and a dark lower-right one."""
        mask = self.inside(points)
        up = np.zeros_like(mask); up[1:, 1:] = mask[:-1, :-1]
        down = np.zeros_like(mask); down[:-1, :-1] = mask[1:, 1:]
        shade = np.full(mask.shape, base)
        shade[mask & ~up] = min(1.0, base + 0.32)
        shade[mask & ~down] = max(0.0, base - 0.28)
        self.lay(mask, shade, ramp, **kw)

    def dot(self, at, colour, size=1, burn=False):
        x, y = int(round(at[0] + self.ox)), int(round(at[1] + self.oy))
        ys, xs = slice(max(0, y), max(0, y + size)), slice(max(0, x), max(0, x + size))
        self.px[ys, xs] = (*colour, 255)
        self.glow[ys, xs] = (*colour, 255) if burn else 0

    def crescent(self, at, inner, outer, start, end, ramp=FOAM, squash=1.0, gap=0.0):
        """The path of a swing: thin where it began, broad and bright where the iron is now."""
        dx, dy = self.x - at[0], (self.y - at[1]) / squash
        r, a = np.hypot(dx, dy), np.degrees(np.arctan2(dy, dx))
        span = end - start
        t = ((a - start) * np.sign(span)) % 360 / abs(span)
        thin = outer - (outer - inner) * np.clip(t, 0, 1) ** 0.7
        mask = (t <= 1) & (r <= outer) & (r >= thin) & (self.dither + 0.47 >= gap)
        self.lay(mask, 0.12 + 0.6 * t + 0.35 * (r - thin) / (outer - inner), ramp, ink=False, burn=True)


def turned(at, offset, degrees):
    c, s = math.cos(math.radians(degrees)), math.sin(math.radians(degrees))
    return (at[0] + offset[0] * c - offset[1] * s, at[1] + offset[0] * s + offset[1] * c)


def joint(a, b, upper, lower, bend):
    """The elbow or knee between two ends. The end is pulled in when it is out of reach."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    d = math.hypot(dx, dy) or 0.01
    reach = min(d, upper + lower - 0.5)
    b = (a[0] + dx / d * reach, a[1] + dy / d * reach)
    k = (upper ** 2 - lower ** 2 + reach ** 2) / (2 * reach)
    h = math.sqrt(max(0.0, upper ** 2 - k ** 2)) * bend
    return (a[0] + dx / d * k - dy / d * h, a[1] + dy / d * k + dx / d * h), b


REST = dict(hip=(0, -43), lean=10, head=(0, 0), nod=0, hn=(37, -42), hf=(-25, -34), ang=22, fn=(18, 0), ff=(-17, 0),
            cage=0.0, lamp=1.0, eye=1.0, sway=0.0, wave=0.0, held=1.0)


def pose(**changes):
    return {**REST, **changes}


def between(a, b, t):
    mix = lambda p, q: tuple(mix(x, y) for x, y in zip(p, q)) if isinstance(p, tuple) else p + (q - p) * t
    return {key: mix(a[key], b[key]) for key in a}


def anchor(f, grip, degrees, ramp=IRON, spread=1.0):
    """spread narrows the flukes, for an anchor seen partly edge-on."""
    at = lambda along, across: turned(grip, (along, across * spread), degrees)
    f.limb(at(-13, 0), at(44, 0), 3, 3.4, ramp)
    f.ball(at(-18, 0), 6.5, 6.5, ramp)
    f.ball(at(-18, 0), 2.6, 2.6, HOLE, ink=False)
    f.limb(at(-6, -12), at(-6, 12), 2.4, 2.4, BRASS)
    for side in (-1, 1):
        f.plate([at(38, side * 1), at(48, side * 2), at(45, side * 13), at(36, side * 23), at(27, side * 29),
                 at(31, side * 20), at(35, side * 11)], ramp, 0.55)
        f.plate([at(34, side * 31), at(16, side * 32), at(28, side * 18)], ramp, 0.7)
    f.plate([at(40, -6), at(54, 0), at(40, 6)], ramp, 0.72)
    for along in (6, 18, 30):
        f.dot(at(along, -2), ramp[5])
    f.limb(at(24, -4), at(28, 4), 1.6, 1.6, WEED, ink=False)


def warden(f, p, smear=None):
    hip, lean = p["hip"], p["lean"]
    on = lambda x, y: turned(hip, (x, y), lean)
    chest, wave = on(3, -32), p["wave"]
    near, back = on(13, -45), on(-13, -42)
    # legs, the far one first
    for foot, side, ramp, iron in ((p["ff"], -8, far(ARMOUR), far(IRON)), (p["fn"], 8, ARMOUR, IRON)):
        top = (hip[0] + side, hip[1] + 2)
        knee, ankle = joint(top, (foot[0] - 1, foot[1] - 11), 18, 18, -1)
        f.limb(top, knee, 9, 7.5, ramp)
        f.limb(knee, ankle, 7.5, 7, ramp)
        x, y = foot
        f.plate([(x - 11, y - 10), (x + 6, y - 12), (x + 11, y - 7), (x + 17, y - 4), (x + 17, y), (x - 12, y)], iron, 0.5)
        f.plate([(x + 7, y - 7), (x + 16, y - 4), (x + 16, y - 1), (x + 7, y - 1)], BRASS if side > 0 else far(BRASS), 0.5, ink=False)
        f.ball(knee, 6, 6, BRASS if side > 0 else far(BRASS))
        if side < 0:
            coat(f, p, on, hip)
            arm(f, back, p["hf"], far(ARMOUR), far(IRON), far(BRASS), 1)
    # belly, barrel and hump
    f.ball(on(1, -9), 19, 15, ARMOUR, lean)
    f.ball(on(-9, -38), 25, 21, ARMOUR, lean - 20)
    f.ball(chest, 27, 24, ARMOUR, lean)
    # riveted seams
    for x, y in ((-24, -20), (-27, -31), (-26, -43), (-19, -54), (-8, -59), (19, -16), (24, -24)):
        f.dot(on(x, y), ARMOUR[5]); f.dot(on(x + 1, y + 1), ARMOUR[0])
    # belt with the toll: keys and a purse, swinging
    f.limb(on(-17, -4), on(19, -4), 3, 3, BRASS)
    f.plate([on(-1, -8), on(7, -8), on(7, 0), on(-1, 0)], BRASS, 0.75)
    for i, x in enumerate((-13, -8, 13)):
        a = on(x, -2)
        swing = math.sin(wave + i * 0.9) * 2 + p["sway"] * 3
        b = (a[0] - swing, a[1] + (11 if i < 2 else 7))
        f.limb(a, b, 0.8, 0.8, BRASS, ink=False)
        if i < 2:
            f.ball(b, 2.6, 2.6, BRASS); f.dot(b, INK)
            f.dot((b[0] + 1, b[1] + 3), BRASS[4]); f.dot((b[0] + 1, b[1] + 5), BRASS[4]); f.dot((b[0] + 2, b[1] + 5), BRASS[3])
        else:
            f.ball((b[0], b[1] + 3), 4.5, 5.5, CLOTH)
    # barnacles and weed on the hump
    for x, y, r in ((-28, -44, 3.6), (-23, -50, 2.8), (-31, -36, 2.4), (-19, -25, 2.6), (-24, -21, 2)):
        f.ball(on(x, y), r, r, BONE); f.dot(on(x, y), INK)
    for i, (x, y, length) in enumerate(((-30, -30, 17), (-25, -23, 12), (-18, -20, 19), (20, -13, 10))):
        a = on(x, y)
        b = (a[0] - 1 - p["sway"] * 4 + math.sin(wave + i) * 1.5, a[1] + length)
        f.limb(a, b, 1.5, 0.8, WEED, ink=False)
    lantern(f, on(4, -26), p)
    # A lifted arm passes in front of the helmet; a lowered one leaves the face clear.
    lifted = p["hn"][1] < -84
    if lifted:
        helm(f, on(21, -62), p)
    # the arm that carries the anchor, over everything
    if p["held"] >= 0.5:
        grip = arm(f, near, p["hn"], ARMOUR, IRON, BRASS, -1, probe=True)
        anchor(f, grip, p["ang"])
    if smear:
        f.crescent(*smear[0], **smear[1])
    arm(f, near, p["hn"], ARMOUR, IRON, BRASS, -1)
    if not lifted:
        helm(f, on(21, -62), p)
    # What is driven into the floor does not show below it.
    f.px[f.oy + 1:] = 0
    f.glow[f.oy + 1:] = 0


def coat(f, p, on, hip):
    """The drowned coat: torn strips that trail behind the hips."""
    pull = p["sway"]
    for i, (x, drop, wide) in enumerate(((-24, 27, 11), (-15, 34, 10), (-6, 29, 9), (4, 25, 9))):
        a = on(x, -12)
        flutter = math.sin(p["wave"] + i * 1.1) * 2.2
        hem = (a[0] - 5 - pull * (15 - i * 2) + flutter, min(-3.0, a[1] + drop + 6 - abs(pull) * 7))
        f.plate([(a[0] - wide * 0.7, a[1]), (a[0] + wide * 0.8, a[1]), (hem[0] + wide * 0.75, hem[1] - 7), (hem[0] + wide * 0.2, hem[1] - 2),
                 (hem[0], hem[1] - 8), (hem[0] - wide * 0.45, hem[1]), (hem[0] - wide * 0.8, hem[1] - 9)], CLOTH, 0.42)


def arm(f, shoulder, hand, plate, iron, brass, bend, probe=False):
    elbow, hand = joint(shoulder, hand, 23, 23, bend)
    if probe:
        return hand
    f.limb(shoulder, elbow, 8, 6.5, plate)
    f.limb(elbow, hand, 7, 8, plate)
    f.ball(elbow, 5.5, 5.5, brass)
    wrist = (hand[0] + (elbow[0] - hand[0]) * 0.32, hand[1] + (elbow[1] - hand[1]) * 0.32)
    f.limb(wrist, hand, 8, 8.5, iron)
    for i in range(3):
        f.dot((hand[0] - 4 + i * 4, hand[1] + 2), INK, 1); f.dot((hand[0] - 4 + i * 4, hand[1] + 3), INK, 1)
    f.ball(shoulder, 13, 11, iron)
    f.limb((shoulder[0] - 11, shoulder[1] + 7), (shoulder[0] + 11, shoulder[1] + 7), 1.6, 1.6, brass)
    for i in (-8, 0, 8):
        x, y = shoulder[0] + i, shoulder[1] - 8 + abs(i) * 0.25
        f.plate([(x - 3.5, y + 1), (x - 1 + i * 0.25, y - 9), (x + 3.5, y + 1)], iron, 0.75)
    return hand


def lantern(f, at, p):
    """The caged fire. Its shutters stand open only while the warden is winded."""
    cage, lamp = p["cage"], p["lamp"]
    f.ball(at, 13, 15, IRON)
    f.ball(at, 10, 12, HOLE, ink=False)
    if lamp > 0.05:
        heat = 0.35 + 0.65 * lamp
        dx, dy = (f.x - at[0]) / 9, (f.y - at[1] - 1) / 11
        d = np.hypot(dx, dy)
        lick = 1 - 0.12 * np.sin(dx * 7 + p["wave"] * 2)
        f.lay(d < lick * heat ** 0.5, np.clip((1.12 - d) * heat, 0, 1), FIRE, ink=False, burn=True)
    slit = 1.6 + 8 * cage
    for side in (-1, 1):
        mask = ((f.x - at[0]) / 10) ** 2 + ((f.y - at[1]) / 12) ** 2 <= 1
        mask &= (f.x - at[0]) * side > slit
        f.lay(mask, 0.46 - 0.1 * side + 0.12 * ((f.y - at[1]) % 6 < 1), IRON, ink=False)
        if cage > 0.5:   # the shutter itself, swung out on its hinge
            x = at[0] + side * 15
            f.plate([(x - 2, at[1] - 11), (x + side * 4, at[1] - 9), (x + side * 4, at[1] + 9), (x - 2, at[1] + 11)], IRON, 0.6)
    f.limb((at[0] - 6, at[1] - 15), (at[0] + 6, at[1] - 15), 1.8, 1.8, BRASS)
    f.limb((at[0] - 6, at[1] + 15), (at[0] + 6, at[1] + 15), 1.8, 1.8, BRASS)


def helm(f, at, p):
    """A diving helmet, with a broken ship's wheel behind it for a crown."""
    at = (at[0] + p["head"][0], at[1] + p["head"][1])
    tilt = p["lean"] * 0.4 + p["nod"]
    for spoke in range(-3, 4):
        if spoke == -2:   # the broken one
            continue
        a = tilt - 90 + spoke * 33
        f.limb(turned(at, (10, 0), a), turned(at, (22, 0), a), 1.5, 2.2, BRASS)
        f.ball(turned(at, (24, 0), a), 2.4, 2.4, BRASS)
    dx, dy = f.x - at[0], f.y - at[1]
    r, a = np.hypot(dx, dy), (np.degrees(np.arctan2(dy, dx)) - tilt + 90) % 360
    f.lay((r > 15) & (r < 18.5) & ((a < 112) | (a > 266)), 0.62 - dy / 60 - dx / 90, BRASS)
    f.ball(at, 13.5, 13, BRASS)
    f.limb(turned(at, (-10, 11), tilt), turned(at, (12, 11), tilt), 3, 3, IRON)
    face = turned(at, (5, 0), tilt)
    f.ball(face, 9.5, 9, IRON)
    f.ball(face, 7, 6.6, HOLE, ink=False)
    for x in (-8, 8):
        f.dot(turned(face, (x, 0), tilt), IRON[5])
    f.dot(turned(at, (-8, -7), tilt), BRASS[5], 2)
    if p["eye"] > 0.1:
        fierce = p["eye"] > 1.3
        for x in (-2.5, 3.5):
            e = turned(face, (x, -1), tilt)
            if p["eye"] < 0.6:
                f.dot(e, GHOST[1], 1, True); f.dot((e[0] + 1, e[1]), GHOST[1], 1, True)
                continue
            f.dot((e[0] - 1, e[1] - 1), GHOST[3], 3, True)
            f.dot(e, GHOST[5], 1, True)
            f.dot((e[0] - 1, e[1] + 2), GHOST[2], 1, True)
            if fierce:   # they burn upward
                f.dot((e[0], e[1] - 3), GHOST[3], 2, True); f.dot((e[0] - 1, e[1] - 5), GHOST[2], 1, True)


# ---------------------------------------------------------------------------------- the poses

KNEEL = pose(hip=(-4, -25), lean=30, head=(4, 9), nod=26, hn=(40, -52), hf=(33, -38), ang=90, fn=(22, 0), ff=(-24, 0), lamp=0.12, eye=0)
RAISED = pose(hip=(-7, -46), lean=-15, head=(-2, 2), nod=-8, hn=(2, -121), hf=(-8, -114), ang=-122, fn=(22, 0), ff=(-23, 0), sway=0.5, eye=1.5)
SLAMMED = pose(hip=(12, -31), lean=36, head=(3, 3), nod=-14, hn=(52, -30), hf=(40, -26), ang=30, fn=(32, 0), ff=(-25, 0), sway=1.4, eye=1.5)
DRAWN = pose(hip=(-9, -39), lean=-12, head=(2, 2), hn=(-45, -66), hf=(28, -62), ang=196, fn=(24, 0), ff=(-28, 0), sway=-0.6, eye=1.5)
CAST = pose(hip=(12, -39), lean=26, head=(2, 0), nod=-8, hn=(62, -62), hf=(-32, -48), held=0, fn=(33, 0), ff=(-28, 0), sway=1.2, eye=1.5)
CROUCH = pose(hip=(-2, -25), lean=32, head=(4, 4), nod=-16, hn=(30, -24), hf=(-24, -18), ang=24, fn=(20, 0), ff=(-22, 0), sway=-0.4, eye=1.5)
RISING = pose(hip=(0, -56), lean=8, head=(0, -2), nod=-14, hn=(8, -128), hf=(-14, -118), ang=-112, fn=(6, -10), ff=(-24, -4), sway=1.0, eye=1.5)
FALLING = pose(hip=(-2, -54), lean=24, head=(4, 0), nod=6, hn=(38, -110), hf=(20, -112), ang=-62, fn=(20, -16), ff=(-18, -20), sway=-1.6, eye=1.5)
COILED = pose(hip=(-2, -32), lean=20, head=(2, 3), nod=-8, hn=(-36, -46), hf=(-28, -58), ang=170, fn=(27, 0), ff=(-27, 0), sway=-1.0, eye=1.5)
SPUN = pose(hip=(2, -36), lean=6, head=(2, 2), hn=(48, -54), hf=(36, -52), ang=0, fn=(27, 0), ff=(-27, 0), sway=1.6, eye=1.5)
BRACED = pose(hip=(-6, -36), lean=-4, head=(-1, 3), nod=10, hn=(30, -26), hf=(-33, -30), ang=74, fn=(26, 0), ff=(-27, 0), lamp=0.75, eye=1.5)
SPIT = pose(hip=(-8, -40), lean=-22, head=(-5, 3), nod=-20, hn=(24, -24), hf=(-42, -48), ang=80, fn=(24, 0), ff=(-30, 0), cage=1, lamp=1.3, sway=0.8, eye=1.5)
PLANTED = pose(hip=(-3, -44), lean=0, head=(-1, 0), nod=-6, hn=(31, -80), hf=(25, -70), ang=90, fn=(22, 0), ff=(-22, 0), sway=0.2, eye=1.5)
RUNG = pose(hip=(1, -36), lean=12, head=(2, 3), nod=6, hn=(34, -52), hf=(27, -43), ang=90, fn=(24, 0), ff=(-23, 0), sway=0.8, lamp=1.3, eye=1.5)
WINDED = pose(hip=(2, -31), lean=38, head=(5, 9), nod=24, hn=(44, -52), hf=(36, -40), ang=90, fn=(24, 0), ff=(-23, 0), cage=1, lamp=1.15, eye=0.4)
STUNNED = pose(hip=(-6, -23), lean=44, head=(7, 13), nod=34, hn=(42, -11), hf=(4, -9), ang=6, fn=(18, 0), ff=(-30, 0), cage=1, lamp=1.2, eye=0)
ROARING = pose(hip=(-4, -43), lean=-20, head=(-5, 0), nod=-28, hn=(47, -78), hf=(-46, -74), ang=-52, fn=(25, 0), ff=(-26, 0), lamp=1.4, sway=0.6, eye=1.5)
DEAD = pose(hip=(-8, -16), lean=62, head=(9, 15), nod=30, hn=(46, -9), hf=(18, -8), ang=4, fn=(14, 0), ff=(-34, 0), cage=1, lamp=0, eye=0)


def ease(a, b, steps, **more):
    return [{**between(a, b, t), "wave": i * 1.1, **more} for i, t in enumerate(steps)]


def idle():
    out = []
    for i in range(6):
        t = i / 6 * math.tau
        rise = math.sin(t)
        out.append(pose(hip=(0, -43 + rise * 1.2), lean=10 + rise * 1.4, head=(0, -rise * 0.8), hn=(37, -42 + rise * 1.8),
                        hf=(-25, -34 + rise * 1.6), ang=22 - rise * 2, wave=t, sway=0.15 * math.cos(t), lamp=0.9 + 0.1 * rise))
    return out


def walk():
    out = []
    for i in range(8):
        t = i / 8 * math.tau
        step = lambda a: (19 * math.cos(a), -max(0.0, math.sin(a)) * 9)
        near, back = step(t), step(t + math.pi)
        fall = abs(math.cos(t))
        out.append(pose(hip=(1, -44 + fall * 4), lean=15 + fall * 3, head=(1, fall * 1.5), hn=(39 - near[0] * 0.25, -42 + fall * 2),
                        hf=(-22 - back[0] * 0.55, -33), ang=20 + fall * 4, fn=(3 + near[0], near[1]), ff=(-1 + back[0], back[1]), wave=t, sway=0.55))
    return out


SWING = ((18, -62), 58, 94)
# Every clip is a row: its name and its frames, each a pose or (pose, smear).
CLIPS = {
    "sleep": ease(KNEEL, {**KNEEL, "hip": (-4, -26), "lamp": 0.22}, (0, 0.5, 1, 0.5)),
    "wake": ease(KNEEL, {**KNEEL, "lamp": 1.2, "eye": 0.4, "head": (3, 6)}, (0.5, 1)) + ease(KNEEL, REST, (0.45, 0.8, 1.0), lamp=1.1, eye=1.0),
    "idle": idle(),
    "walk": walk(),
    "slam_up": ease(REST, RAISED, (0.35, 0.75, 1.0, 1.04)),
    "slam": [(between(RAISED, SLAMMED, 0.55), (SWING, dict(start=-150, end=-25))), (SLAMMED, (SWING, dict(start=-120, end=50))),
             (SLAMMED, (SWING, dict(start=-60, end=54, gap=0.55)))] + ease(SLAMMED, {**SLAMMED, "hip": (11, -33)}, (0.6, 1.0)),
    "throw_wind": ease(REST, DRAWN, (0.4, 0.85, 1.0, 1.04)),
    "throw": [(between(DRAWN, {**CAST, "held": 1}, 0.6), ((((8, -64), 52, 80)), dict(start=-170, end=-20))), CAST] + ease(CAST, {**CAST, "hip": (13, -37)}, (0.5, 1.0)),
    "leap_wind": ease(REST, CROUCH, (0.45, 0.9, 1.0, 1.05)),
    "leap": [between(CROUCH, RISING, 0.7), RISING, between(RISING, FALLING, 0.5), FALLING],
    "land": [(SLAMMED, (((6, -40), 58, 88), dict(start=-80, end=40))), {**SLAMMED, "hip": (11, -28)}, {**SLAMMED, "hip": (11, -32)}],
    "whirl_wind": ease(REST, COILED, (0.45, 0.9, 1.0, 1.05)),
    "whirl": [],
    "ember_wind": ease(REST, BRACED, (0.4, 0.85, 1.0, 1.05)),
    "ember": ease(BRACED, SPIT, (0.6, 1.0, 1.05, 0.98)),
    "toll_wind": ease(REST, PLANTED, (0.4, 0.8, 1.0)),
    "toll": [between(PLANTED, RUNG, 0.6), RUNG, between(RUNG, PLANTED, 0.35), between(RUNG, PLANTED, 0.8)],
    "winded": ease(WINDED, {**WINDED, "hip": (2, -33), "head": (5, 7), "lean": 35}, (0, 0.5, 1, 0.5)),
    "stagger": [between(REST, STUNNED, 0.45)] + ease(STUNNED, {**STUNNED, "hip": (-6, -25), "head": (7, 12)}, (0, 0.5, 1, 0.5)),
    "roar": [between(REST, ROARING, 0.6)] + ease(ROARING, {**ROARING, "head": (-7, -2), "lean": -23}, (0.2, 1, 0.2, 1)),
    "death": [between(REST, STUNNED, 0.5), STUNNED, {**STUNNED, "lamp": 1.5}, {**STUNNED, "lamp": 0.7}, between(STUNNED, DEAD, 0.5),
              {**between(STUNNED, DEAD, 0.8), "lamp": 0.1}, DEAD],
}
for i in range(6):   # the chain whirl: the anchor passes in front, then behind
    a = i / 6 * 360
    grip = (46 * math.cos(math.radians(a)), -52 + 9 * math.sin(math.radians(a)))
    CLIPS["whirl"].append(({**SPUN, "hn": grip, "hf": (grip[0] * 0.7, -54), "ang": a if abs(math.cos(math.radians(a))) > 0.6 else (0 if grip[0] > 0 else 180),
                            "lean": 8 * math.cos(math.radians(a)), "sway": -1.5 * math.cos(math.radians(a))},
                           (((0, -50), 70, 104), dict(start=a - 200, end=a, squash=0.24))))
for clip in ("leap", "throw_wind", "whirl_wind", "slam_up"):
    for i, frame in enumerate(CLIPS[clip]):
        if isinstance(frame, dict):
            frame["wave"] = i * 1.3


# ----------------------------------------------------------------------------- what it fights with

def flying_anchor():
    f = Frame(80, 72, 22, 36)
    anchor(f, (0, 0), 0, spread=0.5)
    return [f]


def link():
    f = Frame(10, 8, 0, 4)
    f.limb((1, 0), (4, 0), 2.2, 2.2, IRON); f.dot((2, -0.5), INK, 1)
    f.limb((6, 0), (9, 0), 1, 1, IRON)
    return [f]


def surge(i):
    """The shockwave: a low, curling crest that runs along the floor to the right."""
    f = Frame(48, 32, 24, 32)
    beat = i / 4 * math.tau
    top = 21 + 1.5 * math.sin(beat)
    lead = f.x - 8
    body = np.where(lead < 0, top * np.exp(-(lead / 17) ** 2), top * np.clip(1 - (lead / 9) ** 2, 0, 1) ** 0.5)
    body = body + 1.6 * np.sin(f.x * 0.7 + beat)
    height = -f.y
    hollow = np.hypot(f.x - 13, f.y + 9 + math.sin(beat)) < 6
    mask = (height < body) & (np.abs(f.x) < 23) & ~hollow
    f.lay(mask, np.clip(0.18 + 0.72 * (height / np.maximum(body, 1)) ** 1.5, 0, 1), FOAM, burn=True)
    rng = np.random.default_rng(i)
    for _ in range(9):
        f.dot((rng.integers(-16, 14), -rng.integers(14, 29)), FOAM[int(rng.integers(3, 6))], int(rng.integers(1, 3)), True)
    return f


def toll_bell():
    f = Frame(32, 36, 16, 34)
    f.ball((0, 0), 4, 4, IRON)
    f.plate([(-6, -28), (6, -28), (9, -21), (10, -11), (15, -3), (15, 0), (-15, 0), (-15, -3), (-10, -11), (-9, -21)], BRASS, 0.5, ink=True)
    body = f.inside([(-6, -28), (6, -28), (9, -21), (10, -11), (15, -3), (15, 0), (-15, 0), (-15, -3), (-10, -11), (-9, -21)])
    f.lay(body, 0.62 - np.abs(f.x + 4) * 0.045 + (f.x < 0) * 0.06, BRASS, ink=False)
    for y in (-22, -8, -2):
        band = body & (np.abs(f.y - y) < 1)
        f.lay(band, 0.8 - np.abs(f.x + 4) * 0.05, BRASS, ink=False)
    f.limb((-3, -31), (3, -31), 1.6, 1.6, IRON)
    for x, y in ((6, -15), (5, -14), (6, -13), (7, -12)):
        f.dot((x, y), INK)
    return [f]


def ember(i):
    f = Frame(16, 16, 8, 8)
    f.ball((0, 0), 5.4 + 0.6 * (i % 2), 5.6 - 0.5 * (i % 2), FIRE, ink=False, burn=True)
    f.ball((-1, -1), 2.6, 2.6, (FIRE[5],) * 6, ink=False, burn=True)
    return f


def blaze(i):
    """The ember burning where it fell."""
    f = Frame(32, 28, 16, 28)
    beat = i / 4 * math.tau
    height = np.zeros((28, 32))
    for k, (x, tall, wide) in enumerate(((-8, 13, 5), (0, 22, 6), (8, 14, 5), (-3, 15, 5), (4, 16, 5))):
        reach = tall * (0.82 + 0.18 * math.sin(beat + k * 1.9))
        height = np.maximum(height, reach * np.clip(1 - np.abs((f.x - x - np.sin(f.y * 0.4 + beat + k) * 1.3) / wide), 0, 1) ** 0.8)
    up = -f.y
    f.lay(up < height, np.clip(1.05 - up / np.maximum(height, 1) * 0.75 - np.abs(f.x) * 0.02, 0, 1), FIRE, ink=False, burn=True)
    return f


def sheet(frames, columns):
    rows = [frames[i:i + columns] for i in range(0, len(frames), columns)]
    w, h = frames[0].w, frames[0].h
    out = [Image.new("RGBA", (w * columns, h * len(rows))) for _ in range(2)]
    for j, row in enumerate(rows):
        for i, frame in enumerate(row):
            for image, art in zip(out, (frame.px, frame.glow)):
                image.paste(Image.fromarray(art, "RGBA"), (i * w, j * h))
    return out


if __name__ == "__main__":
    strips, preview = [], len(sys.argv) > 1
    for name, frames in CLIPS.items():
        row = []
        for entry in frames:
            f = Frame()
            warden(f, *(entry if isinstance(entry, tuple) else (entry,)))
            row.append(f)
        assert len(row) <= COLS, name
        strips.append(row)
        print("%-12s %d" % (name, len(row)))
    body, glow = (Image.new("RGBA", (W * COLS, H * len(strips))) for _ in range(2))
    for j, row in enumerate(strips):
        for i, frame in enumerate(row):
            body.paste(Image.fromarray(frame.px, "RGBA"), (i * W, j * H))
            glow.paste(Image.fromarray(frame.glow, "RGBA"), (i * W, j * H))
    body.save(OUT / "tollkeeper.png"); glow.save(OUT / "tollkeeper_glow.png")
    for name, frames in {"tollkeeper_anchor": flying_anchor(), "tollkeeper_chain": link(), "tollkeeper_wave": [surge(i) for i in range(4)],
                         "tollkeeper_bell": toll_bell(), "tollkeeper_ember": [ember(i) for i in range(2)], "tollkeeper_fire": [blaze(i) for i in range(4)]}.items():
        sheet(frames, len(frames))[0].save(OUT / (name + ".png"))
    if preview:
        back = Image.new("RGBA", body.size, (44, 54, 76, 255))
        back.alpha_composite(body)
        back.convert("RGB").save(sys.argv[1])
