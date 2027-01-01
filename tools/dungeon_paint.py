"""The stone, the openings and the depth layers behind LowTide's rooms: a dungeon built into
a sea cave, with a harbour under its arches. Used by tools/make_room_art.py. Needs numpy and Pillow.

Walls are painted in plain daylight tones together with a height map. The rooms are lit in
Godot, so a wall's dark and warm places come from the lamps and not from the painting.
"""
import math

import numpy as np
from PIL import Image, ImageDraw

BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 - 0.47


def noise(rng, w, h, cell, octaves=3):
    """Smooth value noise, 0 to 1."""
    total, weight, out = 0.0, 1.0, np.zeros((h, w))
    for _ in range(octaves):
        gw, gh = max(2, int(w / cell) + 2), max(2, int(h / cell) + 2)
        grid = Image.fromarray((rng.random((gh, gw)) * 255).astype(np.uint8))
        out += np.asarray(grid.resize((w, h), Image.BICUBIC), float) / 255 * weight
        total += weight
        weight *= 0.5
        cell = max(2, cell / 2)
    return out / total


def dither(rgb, levels):
    """Steps the colours with an ordered pattern, so gradients read as pixel art."""
    h, w = rgb.shape[:2]
    pattern = np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w, None]
    return np.clip(np.round(rgb * levels / 255 + pattern * 0.9) * 255 / levels, 0, 255)


def to_image(rgb, alpha):
    return Image.fromarray(np.dstack([np.clip(rgb, 0, 255), np.clip(alpha, 0, 1) * 255]).astype(np.uint8), "RGBA")


def normals(height, strength=1.6):
    """A normal map for Godot's 2D lights. Its Y axis points up."""
    dy, dx = np.gradient(height)
    n = np.dstack([-dx * strength, dy * strength, np.ones_like(height)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    return Image.fromarray(((n * 0.5 + 0.5) * 255).astype(np.uint8), "RGB")


def pointed(w, h, cx, top, half, bottom):
    """The mask of a pointed arch."""
    yy, xx = np.mgrid[0:h, 0:w]
    spring = top + half * 1.25
    t = np.clip((yy - top) / (spring - top), 0, 1)
    reach = half * np.sin(t * math.pi / 2) ** 0.8
    return (np.abs(xx - cx) <= reach) & (yy >= top) & (yy < bottom)


class Wall:
    """Coursed stone with a height map. Coordinates are in art pixels."""

    def __init__(self, w, h, base, seed):
        self.w, self.h = w, h
        self.rng = np.random.default_rng(seed)
        self.base = np.array(base, float)
        self.rgb = np.zeros((h, w, 3))
        self.height = np.zeros((h, w))
        self.alpha = np.ones((h, w))
        self._courses()

    def _courses(self):
        rng, w, h = self.rng, self.w, self.h
        tone, y, row = np.full((h, w), 0.42), 0, 0
        while y < h:
            course, x = int(rng.integers(13, 21)), -int(rng.integers(0, 30))
            while x < w:
                width = int(rng.integers(20, 46))
                x0, x1, y1 = max(0, x), min(w, x + width - 1), min(h, y + course - 1)
                if x1 > x0:
                    face, lift = 0.86 + rng.normal(0, 0.075), 1.6 + rng.random() * 1.6
                    tone[y:y1, x0:x1] = face
                    self.height[y:y1, x0:x1] = lift
                    tone[y, x0:x1] = face * 1.16
                    tone[y1 - 1, x0:x1] = face * 0.76
                    tone[y:y1, x1 - 1] = face * 0.82
                    for _ in range(int(rng.integers(0, 4))):  # chips
                        px, py = int(rng.integers(x0, x1)), int(rng.integers(y, y1))
                        tone[py:py + 2, px:px + int(rng.integers(1, 5))] *= 0.8
                        self.height[py:py + 2, px:px + 3] -= 0.8
                x += width
            y += course
            row += 1
        broad = noise(rng, w, h, 130)
        tone *= 0.66 + 0.62 * broad
        self.rgb[:] = tone[..., None] * self.base
        cool = noise(rng, w, h, 70)[..., None]
        self.rgb *= 1 + (cool - 0.5) * np.array([-0.16, 0.05, 0.16])
        for _ in range(w * h // 26000):
            self._crack()

    def _crack(self):
        rng = self.rng
        x, y = float(rng.integers(0, self.w)), float(rng.integers(0, self.h))
        angle = rng.random() * math.tau
        for _ in range(int(rng.integers(18, 60))):
            angle += rng.normal(0, 0.45)
            x, y = x + math.cos(angle), y + math.sin(angle)
            if 1 <= x < self.w - 1 and 1 <= y < self.h - 1:
                self.rgb[int(y), int(x)] *= 0.55
                self.height[int(y), int(x)] -= 1.5

    def region(self, x0, y0, x1, y1):
        return slice(max(0, int(y0)), min(self.h, int(y1))), slice(max(0, int(x0)), min(self.w, int(x1)))

    def paint(self, mask, colour, height=None, tone=1.0):
        self.rgb[mask] = np.array(colour, float) * tone
        self.alpha[mask] = 1.0
        if height is not None:
            self.height[mask] = height

    def shade(self, x0, y0, x1, y1, factor):
        ys, xs = self.region(x0, y0, x1, y1)
        self.rgb[ys, xs] *= factor

    def arch(self, cx, top, half, bottom, bars=False, ring=11):
        """An opening in the wall, seen through to the harbour."""
        w, h = self.w, self.h
        outer, inner = pointed(w, h, cx, top - ring, half + ring, bottom), pointed(w, h, cx, top, half, bottom)
        yy, xx = np.mgrid[0:h, 0:w]
        spring = top + half * 1.25
        band = outer & ~inner
        along = np.where(yy < spring, np.degrees(np.arctan2(spring - yy, xx - cx)) / 11, yy / 13).astype(int)
        joint = band & (np.roll(along, 1, 1) != along) | band & (np.roll(along, 1, 0) != along)
        tones = np.array([1.12, 0.98, 1.05, 0.92])[along % 4]
        self.rgb[band] = tones[band][:, None] * self.base
        self.height[band] = 4.0
        self.rgb[joint] *= 0.55
        self.height[joint] = 2.0
        rim = outer & ~pointed(w, h, cx, top - ring + 1, half + ring - 1, bottom)
        self.rgb[rim] = self.base * 1.4
        # the thickness of the wall: a lit reveal on one side, a dark one on the other
        self.alpha[inner] = 0.0
        depth = max(4, half // 7)
        far_side = inner & ~pointed(w, h, cx + depth, top + depth // 2, half, bottom)
        near = inner & ~pointed(w, h, cx - depth // 2, top + depth // 2, half, bottom)
        self.paint(near, self.base * 0.34, 0.5)
        self.paint(far_side, self.base * 0.62, 0.5)
        self.rgb[far_side & ((yy % 13) == 0)] *= 0.6
        sill = (np.abs(xx - cx) <= half + ring + 4) & (yy >= bottom - 5) & (yy < bottom)
        self.paint(sill, self.base * 1.1, 4.5)
        self.rgb[sill & (yy == bottom - 5)] *= 1.35
        if bars:
            self.bars(inner, cx - half, cx + half, top, bottom - 5, 15)

    def bars(self, area, x0, x1, top, bottom, gap):
        yy, xx = np.mgrid[0:self.h, 0:self.w]
        for index, x in enumerate(range(int(x0) + gap // 2, int(x1), gap)):
            end = bottom if self.rng.random() > 0.12 else top + (bottom - top) * 0.55
            bar = area & (xx >= x) & (xx < x + 3) & (yy < end)
            self.paint(bar, (64, 70, 80), 3.0)
            self.rgb[bar & (xx == x)] = (112, 122, 134)
        for y in (top + (bottom - top) // 3, top + (bottom - top) * 3 // 4):
            band = area & (yy >= y) & (yy < y + 4)
            self.paint(band, (58, 62, 72), 3.6)
            self.rgb[band & (yy == int(y))] = (104, 112, 124)

    def cell(self, x, floor, half=34, tall=78, open_door=False):
        """A prison cell: a low vault behind an iron grille."""
        w, h = self.w, self.h
        ring = pointed(w, h, x, floor - tall - 8, half + 8, floor)
        hole = pointed(w, h, x, floor - tall, half, floor)
        yy, xx = np.mgrid[0:h, 0:w]
        self.paint(ring & ~hole, self.base * 1.05, 3.6)
        joints = ring & ~hole & (((yy // 11) != ((yy - 1) // 11)))
        self.rgb[joints] *= 0.55
        gloom = np.clip((yy - floor + tall) / tall, 0, 1)
        self.rgb[hole] = (self.base * 0.2)[None, :] * (0.5 + 0.9 * gloom[hole][:, None])
        self.height[hole] = 0
        back = hole & ((yy % 12 == 0) | ((xx + (yy // 12) * 9) % 26 == 0))
        self.rgb[back] *= 0.6
        self.shackles(x - 6, floor - tall + 22, 16)
        straw = hole & (yy > floor - 5 - 3 * np.sin(xx * 0.4) ** 2)
        self.rgb[straw] = np.where((xx[straw] + yy[straw])[:, None] % 3, (96, 80, 46), (62, 52, 36))
        shut = hole & (xx < x + 2) if open_door else hole
        self.bars(shut, x - half, x + half, floor - tall, floor, 9)

    def shackles(self, x, y, drop):
        for side in (-7, 7):
            for i in range(drop):
                self.dab(x + side + (i // 2) % 2, y + i, 2, 1, (86, 92, 104) if i % 4 < 2 else (52, 56, 66))
            self.dab(x + side - 2, y + drop, 6, 5, (98, 104, 116))
            self.dab(x + side, y + drop + 1, 2, 3, (12, 14, 18))

    def dab(self, x, y, w, h, colour, height=None):
        ys, xs = self.region(x, y, x + w, y + h)
        self.rgb[ys, xs] = colour
        self.alpha[ys, xs] = 1.0
        if height is not None:
            self.height[ys, xs] = height

    def pier(self, cx, top, bottom, half=17):
        """An engaged column, round enough to catch a lamp from either side."""
        ys, xs = self.region(cx - half, top, cx + half, bottom)
        across = (np.arange(xs.start, xs.stop) - cx + 0.5) / half
        round_ = np.sqrt(np.clip(1 - across ** 2, 0, 1))
        rows = np.arange(ys.start, ys.stop)
        tone = (0.52 + 0.55 * round_)[None, :] * (0.94 + 0.1 * ((rows // 26) % 2))[:, None]
        grime = noise(self.rng, xs.stop - xs.start, ys.stop - ys.start, 26)
        self.rgb[ys, xs] = (tone * (0.82 + 0.36 * grime))[..., None] * self.base
        self.alpha[ys, xs] = 1.0
        self.height[ys, xs] = 3 + round_[None, :] * half * 0.8
        for y in range(int(bottom) - 26, int(top), -26):
            self.shade(cx - half, y, cx + half, y + 1, 0.55)
            self.shade(cx - half, y + 1, cx + half, y + 2, 1.2)
        for y, extra, tall in ((bottom - 10, 7, 10), (bottom - 16, 3, 6), (top, 9, 8), (top + 8, 4, 6)):
            self.dab(cx - half - extra, y, (half + extra) * 2, tall, self.base * 0.98, 12)
            self.dab(cx - half - extra, y, (half + extra) * 2, 1, self.base * 1.5)
            self.dab(cx - half - extra, y + tall - 1, (half + extra) * 2, 1, self.base * 0.4)

    def rib(self, x0, x1, spring, rise):
        """A vault rib leaping between two columns, with the vault dark above it."""
        yy, xx = np.mgrid[0:self.h, 0:self.w]
        middle, half = (x0 + x1) / 2, (x1 - x0) / 2
        inside = np.abs(xx - middle) <= half
        curve = spring - rise * np.sqrt(np.clip(1 - (np.abs(xx - middle) / half) ** 1.7, 0, 1))
        above = inside & (yy < curve)
        self.rgb[above] *= np.clip(1 - (curve - yy)[above] / 90, 0.3, 0.72)[:, None]
        band = inside & (yy >= curve - 4) & (yy < curve + 5)
        self.paint(band, self.base * 0.92, 6.0)
        self.rgb[inside & (np.abs(yy - curve - 4) < 1)] = self.base * 1.35
        self.rgb[band & ((xx // 14) != ((xx - 1) // 14))] *= 0.6

    def drain(self, cx, cy, radius):
        yy, xx = np.mgrid[0:self.h, 0:self.w]
        d = np.hypot(xx - cx, yy - cy)
        self.paint(d <= radius + 5, self.base * 1.08, 5.0)
        self.rgb[(d <= radius + 5) & (((np.degrees(np.arctan2(yy - cy, xx - cx)) // 24) % 2) == 0)] *= 0.86
        self.paint(d <= radius, (9, 13, 16), 0.0)
        for x in range(int(cx - radius), int(cx + radius), 7):
            self.paint((d <= radius) & (xx >= x) & (xx < x + 2), (74, 82, 88), 2.0)
        self.stain(cx, cy + radius, radius, 90)

    def stain(self, cx, top, half, length, colour=(52, 74, 58)):
        """Slime that has run down the wall."""
        for x in range(int(cx - half), int(cx + half)):
            run = int(length * (0.35 + 0.65 * self.rng.random()) * (1 - abs(x - cx) / (half + 1)) ** 0.5)
            ys, xs = self.region(x, top, x + 1, top + run)
            if ys.stop > ys.start and xs.stop > xs.start:
                k = np.linspace(0.62, 0.1, ys.stop - ys.start)[:, None, None]
                self.rgb[ys, xs] = self.rgb[ys, xs] * (1 - k) + np.array(colour) * k

    def moss(self, line, depth, amount=0.5):
        """Weed and moss gathering just above a wet floor."""
        field = noise(self.rng, self.w, self.h, 18)
        yy = np.arange(self.h)[:, None]
        near = np.clip(1 - np.abs(yy - line) / depth, 0, 1) * (yy <= line + 4)
        speck = self.rng.random((self.h, self.w))
        mask = (field * 0.7 + near * 0.6 + speck * 0.12 > 1.12 - amount * 0.3) & (self.alpha > 0)
        self.rgb[mask] = self.rgb[mask] * 0.55 + np.array((44, 66, 48)) * (0.35 + 0.6 * field[mask][:, None])
        self.height[mask] += 0.8
        self.rgb[mask & ~np.roll(mask, 1, 0)] *= 1.18

    def tide_line(self, y):
        """Below the old waterline the stone is darker, and salt marks where it stood."""
        yy = np.arange(self.h)[:, None, None]
        self.rgb *= np.where(yy > y, (0.7, 0.86, 0.84), (1, 1, 1))
        for _ in range(self.w // 5):
            x, off = int(self.rng.integers(0, self.w)), int(self.rng.integers(-3, 3))
            self.dab_over(x, y + off, int(self.rng.integers(3, 14)), 1, (150, 166, 160), 0.4)

    def dab_over(self, x, y, w, h, colour, k):
        ys, xs = self.region(x, y, x + w, y + h)
        self.rgb[ys, xs] = self.rgb[ys, xs] * (1 - k) + np.array(colour) * k

    def chain(self, cx, top, length):
        for i, y in enumerate(range(int(top), int(top + length), 5)):
            if i % 2:
                self.dab(cx - 1, y, 2, 5, (96, 102, 112), 4)
            else:
                self.dab(cx - 2, y, 5, 6, (70, 76, 86), 5)
                self.dab(cx, y + 2, 1, 2, (20, 24, 30))

    def cage(self, cx, top, length, dead=True):
        """A hanging cage; not every guest was let out."""
        self.chain(cx, top, length)
        y, iron, lit = int(top + length), (60, 62, 70), (116, 118, 126)
        for i in range(8):
            self.dab(cx - 3 - i * 2, y + i, 7 + i * 4, 1, iron, 6)
        for x in range(cx - 17, cx + 18, 6):
            self.dab(x, y + 8, 2, 42, iron, 6)
            self.dab(x, y + 8, 1, 42, lit)
        if dead:
            bone = (176, 170, 148)
            self.dab(cx - 4, y + 28, 7, 6, bone)
            self.dab(cx - 3, y + 30, 2, 2, (20, 18, 20))
            self.dab(cx + 1, y + 30, 2, 2, (20, 18, 20))
            self.dab(cx - 6, y + 36, 12, 2, bone)
            self.dab(cx - 5, y + 40, 10, 2, bone)
            self.dab(cx - 9, y + 46, 16, 2, bone)
        for yy in (y + 8, y + 28, y + 50):
            self.dab(cx - 18, yy, 37, 3, iron, 7)
            self.dab(cx - 18, yy, 37, 1, lit)

    def weather(self, top_fade=90):
        """Roof shadow, applied last so that every fixture sits in it."""
        yy = np.arange(self.h)[:, None, None]
        self.rgb *= np.clip(0.3 + yy / top_fade * 0.7, 0.3, 1)

    def image(self):
        return to_image(dither(self.rgb, 26), self.alpha)


# --------------------------------------------------------------------------- depth layers

def _layer(w, h):
    image = Image.new("L", (w, h), 0)
    return image, ImageDraw.Draw(image)


def _tiled(draw_one, w):
    """Draws a thing three times, so what crosses the edge comes back on the other side."""
    for shift in (-w, 0, w):
        draw_one(shift)


def _ship(d, x, sea, size, masts):
    """A moored hull with bare rigging."""
    s = size
    d.polygon([(x - 62 * s, sea - 20 * s), (x - 40 * s, sea - 15 * s), (x + 38 * s, sea - 15 * s),
               (x + 60 * s, sea - 28 * s), (x + 46 * s, sea + 3), (x - 48 * s, sea + 3)], fill=255)
    d.line([(x + 58 * s, sea - 26 * s), (x + 88 * s, sea - 42 * s)], fill=255, width=max(1, int(2 * s)))
    d.rectangle([x - 60 * s, sea - 32 * s, x - 34 * s, sea - 14 * s], fill=255)
    for i in range(masts):
        mx = x + (-28 + i * 56 / max(1, masts - 1) if masts > 1 else 0) * s
        tall = (96 if i % 2 else 82) * s
        d.line([(mx, sea - 14 * s), (mx, sea - tall)], fill=255, width=max(1, int(3 * s)))
        for k, wide in ((0.45, 26), (0.68, 20), (0.86, 12)):
            yy = sea - tall * k - 6 * s
            d.line([(mx - wide * s, yy), (mx + wide * s, yy)], fill=255, width=max(1, int(2 * s)))
            d.rectangle([mx - wide * s * 0.8, yy, mx + wide * s * 0.8, yy + 4 * s], fill=255)
        for side in (-1, 1):
            d.line([(mx, sea - tall), (mx + side * 34 * s, sea - 15 * s)], fill=255, width=1)


def _arcade(d, w, spring, base, pitch, column, offset, roof):
    """A row of giant arches, cut out of a slab of stone."""
    d.rectangle([0, roof, w, base], fill=255)
    for i in range(-1, w // pitch + 2):
        left, right = i * pitch + offset + column, (i + 1) * pitch + offset
        cx, half = (left + right) / 2, (right - left) / 2
        shape = [(left, base + 2)]
        for k in range(25):
            t = -1 + k / 12
            shape.append((cx + half * t, spring - half * 1.15 * (1 - abs(t) ** 1.7) ** 0.62))
        shape.append((right, base + 2))
        d.polygon(shape, fill=0)


def harbour(w=1024, h=720, seed=3):
    """FAR: the sea cave the castle stands in, with its drowned harbour. Tiles sideways."""
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    sea, moon = 470, (462, 268)
    rgb = np.zeros((h, w, 3))
    t = np.clip(yy / sea, 0, 1)[..., None]
    rgb[:] = np.array((10, 17, 34)) * (1 - t) + np.array((46, 92, 112)) * t
    dx = np.minimum(np.abs(xx - moon[0]), w - np.abs(xx - moon[0]))
    far = np.hypot(dx, (yy - moon[1]) * 1.1)
    rgb += np.exp(-(far / 190) ** 1.4)[..., None] * np.array((70, 104, 112))
    wrap = noise(rng, w, h, 100, 4)
    seam = np.clip(np.minimum(xx, w - xx) / 90, 0, 1)
    clouds = (wrap * seam + noise(rng, w, h, 100, 4) * 0 + 0.5 * (1 - seam))
    rgb *= (0.72 + 0.56 * clouds)[..., None]
    rgb[far < 34] = (206, 226, 222)
    rgb[(far < 34) & (np.hypot(xx - moon[0] - 9, yy - moon[1] + 6) < 8)] = (174, 200, 202)
    rgb[(np.hypot(xx - moon[0] + 12, yy - moon[1] - 10) < 6)] = (178, 204, 206)

    def lay(mask_image, colour, haze, rim=0.0):
        mask = np.asarray(mask_image, float) / 255
        k = np.clip((yy - 150) / 330, 0, 1)[..., None] * haze
        tone = np.array(colour, float) * (1 - k) + np.array((52, 98, 114)) * k
        rgb[:] = rgb * (1 - mask[..., None]) + tone * mask[..., None]
        if rim:
            edge = (mask > 0.5) & (np.roll(mask, 1, 0) < 0.5)
            rgb[edge] = rgb[edge] * (1 - rim) + np.array((130, 176, 180)) * rim

    layer, d = _layer(w, h)                       # the lighthouse on its rock
    d.polygon([(300, sea), (326, sea - 22), (352, sea - 30), (392, sea - 20), (424, sea)], fill=255)
    d.polygon([(348, sea - 24), (353, sea - 128), (367, sea - 128), (372, sea - 24)], fill=255)
    d.rectangle([349, sea - 132, 371, sea - 128], fill=255)
    d.rectangle([354, sea - 146, 366, sea - 132], fill=255)
    d.polygon([(351, sea - 146), (360, sea - 156), (369, sea - 146)], fill=255)
    for x, s, m in ((560, 0.55, 3), (742, 0.42, 2)):
        _ship(d, x, sea, s, m)
    lay(layer, (34, 66, 86), 0.55, 0.3)
    layer, d = _layer(w, h)                       # the farthest vault
    _arcade(d, w, 330, sea, 256, 26, 60, 0)
    lay(layer, (24, 48, 68), 0.75, 0.25)
    layer, d = _layer(w, h)
    _tiled(lambda s: _ship(d, 196 + s, sea + 8, 1.0, 3), w)
    _tiled(lambda s: _ship(d, 880 + s, sea + 10, 0.85, 2), w)
    lay(layer, (20, 40, 58), 0.45, 0.35)
    layer, d = _layer(w, h)                       # the nearer vault, with cages and cranes
    _arcade(d, w, 300, sea + 22, 512, 58, 150, 0)
    for x, drop in ((420, 214), (470, 160), (700, 190), (80, 170), (960, 230)):
        d.line([(x, 0), (x, drop)], fill=255, width=1)
        d.rectangle([x - 9, drop, x + 9, drop + 26], outline=255, width=2)
        for bar in (-4, 0, 4):
            d.line([(x + bar, drop), (x + bar, drop + 26)], fill=255)
    lay(layer, (13, 27, 42), 0.5, 0.3)

    # the water throws the scene back, broken by ripples
    source = rgb[:sea].copy()
    for y in range(sea, h):
        depth = y - sea
        row = sea - 1 - min(sea - 1, int(depth * 1.45))
        shift = int(3 * math.sin(depth * 0.9) + 2 * math.sin(depth * 0.37))
        fade = max(0.16, 0.7 - depth / 330)
        rgb[y] = np.roll(source[row], shift, 0) * fade + np.array((8, 26, 36)) * (1 - fade)
    for _ in range(420):
        y = sea + int(rng.random() ** 1.6 * (h - sea - 4))
        x = int(rng.normal(moon[0], 14 + (y - sea) * 0.32)) if rng.random() < 0.6 else int(rng.integers(0, w))
        for i in range(int(rng.integers(3, 14))):
            rgb[y, (x + i) % w] = rgb[y, (x + i) % w] * 0.5 + np.array((140, 188, 188)) * 0.5
    # lamplight in a few far windows
    for x, y in ((360, sea - 139), (182, sea - 18), (232, sea - 12), (860, sea - 14), (548, sea - 9),
                 (24, 390), (178, 342), (672, 372), (690, 418)):
        glow = np.exp(-np.hypot(xx - x, yy - y) / 7)[..., None]
        rgb += glow * np.array((150, 86, 30))
        rgb[y - 1:y + 2, x - 1:x + 1] = (255, 206, 128)
    return to_image(dither(rgb, 22), np.ones((h, w)))


def undercroft(w=1280, h=720, seed=8):
    """MID: the columns, gantries and hulls between the wall and the harbour. Tiles sideways."""
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    layer, d = _layer(w, h)
    _arcade(d, w, 330, h, 640, 92, 230, 0)
    for x, drop in ((60, 250), (520, 170), (548, 230), (760, 200), (1130, 260)):
        for y in range(0, drop, 6):
            d.rectangle([x - 1, y, x + 1, y + 3], fill=255)
            d.rectangle([x - 2, y + 3, x + 2, y + 5], fill=255)
    for x, y in ((60, 250), (760, 200)):
        d.polygon([(x - 18, y + 10), (x, y), (x + 18, y + 10)], fill=255)
        for bar in range(-17, 18, 6):
            d.rectangle([x + bar, y + 10, x + bar + 1, y + 56], fill=255)
        for band in (10, 32, 54):
            d.rectangle([x - 18, y + band, x + 19, y + band + 3], fill=255)
    # a harbour crane on its trestle
    d.polygon([(470, h), (482, 398), (500, 398), (512, h)], fill=255)
    d.polygon([(480, 410), (486, 380), (634, 300), (640, 306), (500, 400)], fill=255)
    d.line([(486, 380), (470, 440)], fill=255, width=5)
    d.line([(634, 304), (634, 440)], fill=255, width=2)
    d.polygon([(616, 452), (634, 438), (652, 452), (652, 476), (616, 476)], fill=255)
    # quay timber
    for x in range(-20, w, 96):
        d.rectangle([x, 560, x + 8, h], fill=255)
    d.rectangle([0, 556, w, 566], fill=255)
    for x in range(330, 830, 62):
        d.rectangle([x, 530, x + 4, 556], fill=255)
    d.line([(330, 534), (830, 534)], fill=255, width=2)
    for x, y, s in ((1010, 556, 34), (1046, 556, 24), (1014, 522, 26), (150, 556, 28)):
        d.rectangle([x, y - s, x + s, y], fill=255)
    mask = np.asarray(layer, float) / 255
    k = np.clip((yy - 200) / 460, 0, 1)[..., None]
    rgb = np.array((8, 15, 26)) * (1 - k) + np.array((27, 54, 68)) * k
    grain = noise(rng, w, h, 30)
    rgb = rgb * (0.8 + 0.4 * grain)[..., None]
    courses = (yy % 22 < 1) | ((xx + (yy // 22) * 17) % 46 < 1)
    rgb[courses] *= 0.72
    solid = mask > 0.5
    rgb[solid & ~np.roll(solid, 1, 1)] = (56, 96, 110)
    rgb[solid & ~np.roll(solid, 1, 0)] = (74, 120, 130)
    return to_image(dither(rgb, 30), mask)


def beam(w=96, h=256):
    """A sheet of moonlight: soft at its sides, and gone before it lands."""
    yy, xx = np.mgrid[0:h, 0:w]
    side = np.sin(np.clip((xx + 0.5) / w, 0, 1) * math.pi) ** 1.3
    streaks = 0.7 + 0.3 * np.sin(xx * 0.21) * np.sin(xx * 0.083 + 1)
    down = np.clip(yy / 50, 0, 1) * np.clip((h - yy) / (h * 0.8), 0, 1)
    return to_image(np.full((h, w, 3), 255.0), side * streaks * down)


def stone_tile(base, seed, size=64):
    """The walkable stone: a body that tiles, with its height map."""
    rng = np.random.default_rng(seed)
    tone, height = np.full((size, size), 0.36), np.zeros((size, size))
    for row in range(4):
        x, offset = 0, row % 2 * 9
        for width in (22, 19, 23):
            cells = (np.arange(x, x + width - 1) + offset) % size
            face = 0.72 + rng.normal(0, 0.06)
            tone[np.ix_(range(row * 16, row * 16 + 15), cells)] = face
            tone[row * 16, cells] = face * 1.25
            tone[row * 16 + 14, cells] = face * 0.72
            height[np.ix_(range(row * 16, row * 16 + 15), cells)] = 2.5 + rng.random()
            x += width
    tone *= 0.85 + 0.3 * rng.random((size // 4, size // 4)).repeat(4, 0).repeat(4, 1) * 0.6
    return dither(tone[..., None] * np.array(base, float), 26), height


def stone_cap(base, edge, seed, width=64):
    """The worn, lit lip along the top of stone you can stand on."""
    rng = np.random.default_rng(seed)
    rgb = np.zeros((9, width, 3))
    for y, k in enumerate((1.5, 1.3, 1.12, 1.0, 0.95, 0.9, 0.8, 0.5, 0.35)):
        rgb[y] = np.array(base, float) * k
    rgb[0], rgb[1] = edge, np.array(edge) * 0.75
    for x in (0, 20, 43):
        rgb[2:8, x] *= 0.5
    for _ in range(9):
        x, run = int(rng.integers(0, width)), int(rng.integers(2, 5))
        rgb[2:2 + run, x:x + int(rng.integers(2, 6))] = np.array((78, 112, 70)) * (0.7 + 0.4 * rng.random())
    return rgb


def soft(size=128):
    """A round falloff in few steps: lamp halos and mist."""
    yy, xx = np.mgrid[0:size, 0:size]
    d = np.hypot(xx - size / 2 + 0.5, yy - size / 2 + 0.5) / (size / 2)
    a = np.clip(1 - d, 0, 1) ** 2
    a = np.round(a * 14 + np.tile(BAYER, (size // 4, size // 4)) * 0.9) / 14
    return to_image(np.full((size, size, 3), 255.0), np.clip(a, 0, 1))
