"""Draws the lamplighter in assets/sprites/player/lamplighter/ and writes his SpriteFrames.
Run from the project root: python tools/make_player_art.py

One art pixel is two world units, the same as the rooms (make_room_art.py). Every frame is a
64x64 cell facing right with the feet on row 56 and the body centred on x=32. A pose is a few
numbers, so all clips share one head, one cloak and one lantern and cannot drift apart.
"""
import math, pathlib
from PIL import Image

OUT = pathlib.Path("assets/sprites/player/lamplighter")
FRAMES = pathlib.Path("sprite/player/player_frames.tres")
CELL, GROUND, CX = 64, 56, 32

# The cloak keeps the depths of the first lamplighter's, leaning further into blue because the
# lantern light pulls it green. Mixed dark on purpose: the lantern's own
# light (castle_depths.gd) lifts every colour about a third.
PAL = {
    "H": "#30516e", "L": "#223d5a", "M": "#182b45", "D": "#111d34", "S": "#0b1225",  # cloak, light to deep
    "K": "#070a14",                                                                    # the empty hood
    "E": "#dbe6ee", "W": "#ffffff", "e": "#8197a6",                                    # eyes, and a closing lid
    "F": "#d9822b", "Y": "#ffc266", "o": "#c4602a",                                    # flame and ember
    "C": "#9c5530", "B": "#6b3827",                                                    # copper trim, scarf
    "s": "#a3adb3", "g": "#5b6673", "p": "#533629",                                    # hook steel, pole
    "b": "#3f3447", "k": "#211c2c",                                                    # boots
    "u": "#75898d", "t": "#66b4ba",                                                    # dust, bubble
}
RGB = {k: tuple(int(v[i:i + 2], 16) for i in (1, 3, 5)) + (255,) for k, v in PAL.items()}

# The hood, 17 wide. The face opening is where the eyes go; they are drawn per pose.
HEAD = [
    "....LLLLLL.......",
    "..HLLLLLMMMMM....",
    ".HLLLMMMMMMMMM...",
    "HLLLMMMMMMMMMMD..",
    "HLLMMMMCCCCCMMDD.",
    "HLLMMCCKKKKKKCMD.",
    "HLMMCKKKKKKKKKDD.",
    "LLMMCKKKKKKKKKKD.",
    "LMMDCKKKKKKKKKKD.",
    "LMMDDKKKKKKKKKKD.",
    "MMMDDKKKKKKKKKKD.",
    "MMDDDKKKKKKKKKCD.",
    ".MDDDDKKKKKKKCD..",
    "..DDDSDKKKKCCD...",
    "...SDDDDDDDDS....",
]
LANTERN = ["..g..", ".g.g.", "BCCCB", "CoFoC", "CFYFC", "CFYFC", "BCCCB"]
LANTERN_OUT = ["..g..", ".g.g.", "BBCBB", "BkKkB", "BKkKB", "BkKkB", "BBBBB"]
LANTERN_LOW = ["..g..", ".g.g.", "BCCCB", "CoFoC", "CoYFC", "CFYoC", "BCCCB"]


class Frame:
    def __init__(self):
        self.im = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
        self.px = self.im.load()

    def put(self, x, y, c):
        x, y = int(math.floor(x + 0.5)), int(math.floor(y + 0.5))
        if 0 <= x < CELL and 0 <= y < CELL:
            self.px[x, y] = RGB[c] if isinstance(c, str) else c

    def stamp(self, rows, x, y):
        for r, row in enumerate(rows):
            for q, c in enumerate(row):
                if c != ".":
                    self.put(x + q, y + r, c)

    def line(self, a, b, c, thick=1):
        n = int(max(abs(b[0] - a[0]), abs(b[1] - a[1]), 1) * 2)
        for i in range(n + 1):
            x, y = a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n
            for k in range(thick):
                self.put(x, y + k, c)


def curve(points, n=40):
    """A smooth line through the points, as (x, y) samples."""
    p = [points[0], *points, points[-1]]
    out = []
    for i in range(1, len(p) - 2):
        for j in range(n):
            t = j / n
            out.append(tuple(0.5 * (2 * p[i][k] + (p[i + 1][k] - p[i - 1][k]) * t
                       + (2 * p[i - 1][k] - 5 * p[i][k] + 4 * p[i + 1][k] - p[i + 2][k]) * t * t
                       + (3 * p[i][k] - p[i - 1][k] - 3 * p[i + 1][k] + p[i + 2][k]) * t ** 3) for k in (0, 1)))
    return out + [points[-1]]


def cloak(f, spine, widths, phase=0.0, opening=True, tatter=2.0, floor=CELL):
    """Cloth hung along a spine. Lit on the back edge, falling into shadow toward the front."""
    line = curve(spine)
    last = len(line) - 1
    for y in range(floor):
        for x in range(CELL):
            i = min(range(last + 1), key=lambda j: (line[j][0] - x) ** 2 + (line[j][1] - y) ** 2)
            a, b = line[max(i - 2, 0)], line[min(i + 2, last)]
            tx, ty = b[0] - a[0], b[1] - a[1]
            size = math.hypot(tx, ty) or 1.0
            dx, dy = x - line[i][0], y - line[i][1]
            along = (dx * tx + dy * ty) / size
            side = (dx * -ty + dy * tx) / size * -1.0  # + is the front when the cloth hangs down
            t = i / last
            w = widths[0] + (widths[1] - widths[0]) * t ** 0.8
            s = side / w
            if abs(s) > 1.0 or (i == 0 and along < -1.0):
                continue
            notch = tatter * (0.5 + 0.5 * math.sin(side * 1.7 + phase))
            if i == last and along > 0.6 - notch * 0.4 or (last - i) / last * size_of(line) < notch * 0.55:
                continue
            fold = 0.12 * math.sin(t * 5.0 + phase)
            c = "H" if s < -0.82 and t < 0.75 else "L" if s < -0.5 + fold else "M" if s < 0.08 + fold else "D" if s < 0.6 else "S"
            if opening and t > 0.35 and 0.18 + fold < s < 0.18 + 0.55 * min((t - 0.35) * 2.6, 1.0) + fold:
                c = "K"
            f.put(x, y, c)


def size_of(line):
    return math.dist(line[0], line[len(line) // 2]) + math.dist(line[len(line) // 2], line[-1])


def hook(f, grip, angle, length=19, back=6):
    """The lamplighter's pole. angle 0 points forward, 90 up. The crook curls over the tip."""
    a = math.radians(angle)
    ux, uy = math.cos(a), -math.sin(a)
    tail, tip = (grip[0] - ux * back, grip[1] - uy * back), (grip[0] + ux * length, grip[1] + uy * length)
    f.line(tail, tip, "p")
    turn = 1.0 if abs(angle) <= 90 else -1.0
    nx, ny = -uy * turn, ux * turn
    for i in range(25):
        r = math.pi * 1.05 * i / 24
        x = tip[0] + nx * 3.5 * (1 - math.cos(r)) + ux * 4.0 * math.sin(r)
        y = tip[1] + ny * 3.5 * (1 - math.cos(r)) + uy * 4.0 * math.sin(r)
        f.put(x - ux, y - uy, "g")
        f.put(x, y, "s")


def boot(f, x, y, tilt=0):
    """A small boot whose sole is on row y. tilt lifts the heel (1) or the toe (-1)."""
    for q, r, c in ((0, 2, "b"), (1, 2, "b"), (0, 1, "b"), (1, 1, "b"), (0, 0, "k"), (1, 0, "k"), (2, 0, "k"), (2, 1, "b"), (0, 3, "k"), (1, 3, "k"), (0, 4, "k"), (1, 4, "k")):
        f.put(x + q, y - r - (1 if tilt > 0 and q == 0 else 0) - (1 if tilt < 0 and q == 2 else 0), c)


# The eyes are a sprite of their own, so the game can blink them (player_eyes.gd). Each body frame
# only remembers where they belong and which of these moods it is in.
MOODS = ["open", "half", "shut", "wide", "fierce", "hurt"]
EYE_W, EYE_H = 8, 4


def eye_sheet():
    sheet = Image.new("RGBA", (EYE_W * len(MOODS), EYE_H), (0, 0, 0, 0))
    for m, mood in enumerate(MOODS):
        for left, inner in ((0, 1), (5, 0)):  # the inner column is the one nearer the nose
            rows = {"open": ["..", "WW", "EE", "EE"], "half": ["..", "..", "EE", "EE"], "shut": ["..", "..", "..", "ee"],
                    "wide": ["WW", "WW", "EE", "EE"], "fierce": ["..", "W." if inner else ".W", "WW", "EE"],
                    "hurt": ["..", "W." if inner else ".W", ".W" if inner else "W.", "W." if inner else ".W"]}[mood]
            for y, row in enumerate(rows):
                for x, c in enumerate(row):
                    if c != ".":
                        sheet.putpixel((m * EYE_W + left + x, y), RGB[c])
    return sheet


def pose(x=0, y=0, lean=0, neck=None, head=(0, 0), mood="open", look=0, hem=(0, 0), width=(4.6, 9.2), phase=0.0,
         feet=((-5, 0, 0), (2, 0, 0)), tail=((-5, 1), (-9, 3), (-12, 6)), tip=((-3, -2), (-6, -1)), hand=(10, -11),
         swing=0, flame=0, back_hook=True, held=None, spine=None, opening=True, arm=True, fx=(), sunk=False, tatter=2.6,
         free=None):
    """x, y move the body; feet are placed on the ground on their own. All offsets are from the hips' centre."""
    f = Frame()
    bx, by = CX + x, GROUND + y
    nx, ny = neck if neck else (bx + lean, by - 17)
    hx, hy = nx - 8 + head[0], ny - 14 + head[1]
    if back_hook:
        hook(f, (nx - 4, ny + 6), 138, 11, 4)
    for fx_, fy, tilt in feet:
        boot(f, CX + fx_, GROUND + fy, tilt)
    line = spine or [(nx, ny), (nx - 1 + (bx - nx) * 0.4, ny + 6), (bx - 1 + hem[0], min(by, GROUND) - 2 + hem[1])]
    cloak(f, line, width, phase, opening, tatter, CELL if sunk else GROUND - 1)
    # Scarf: its loose end is the last thing to follow every move.
    pts = curve([(nx - 3, ny + 2), *[(nx + a, ny + b) for a, b in tail]], 12)
    for i, (px_, py) in enumerate(pts):
        f.put(px_, py, "C"); f.put(px_, py + 1, "B" if i < len(pts) * 0.8 else "C")
    f.line((nx - 4, ny), (nx + 5, ny), "C"); f.line((nx - 3, ny + 1), (nx + 4, ny + 1), "B")
    # The point of the hood trails behind the head.
    last = (hx + 3, hy + 2)
    for i, (a, b) in enumerate(tip):
        to = (hx + 3 + a, hy + 2 + b)
        f.line(last, to, "L" if i == 0 else "M", 3 - i if i < 2 else 1)
        last = to
    f.stamp(HEAD, hx, hy)
    f.im.info["eyes"] = (round(hx) + 6 + look, round(hy) + 6, MOODS.index(mood))
    if free:  # the empty hand, for strokes and balance
        fx_, fy = nx + free[0], ny + free[1]
        f.line((nx - 1, ny + 4), (fx_, fy), "L", 2); f.line((nx - 1, ny + 6), (fx_, fy + 2), "D")
        f.put(fx_, fy, "C"); f.put(fx_, fy + 1, "C")
    ax, ay = nx + hand[0], ny + 17 + hand[1]
    if not sunk:
        ay = min(ay, GROUND - 7)  # the lantern rests on the floor, never in it
    if held:
        gx, gy, angle = held[:3]
        grip = (nx + gx, ny + 17 + gy)
        hook(f, grip, angle, held[3] if len(held) > 3 else 17, 5)
        f.line((nx + 1, ny + 4), grip, "M", 2); f.put(*grip, "C"); f.put(grip[0], grip[1] + 1, "C")
    if arm:
        shoulder = 1 if sunk else 4
        f.line((nx + 3, ny + shoulder), (ax, ay), "M", 2); f.line((nx + 3, ny + shoulder + 2), (ax - 1, ay + 2), "D")
        f.put(ax, ay, "C"); f.put(ax, ay + 1, "C")
        f.stamp(LANTERN if flame % 2 == 0 else LANTERN_LOW, round(ax) - 2 + swing, round(ay) + 1)
    for a, b, c in fx:
        f.put(CX + a, GROUND + b, c)
    return f.im


def dust(x, step):
    puff = [[(0, 0), (1, 0), (2, 0), (0, -1), (1, -1), (-1, 0)], [(-1, -1), (1, -2), (2, 0), (-2, 0)], [(-3, -1), (0, -3)]]
    return [(x + a - step, b, "u") for a, b in puff[step]] if step < 3 else []


CLIPS = {}


def clip(name, fps, loop, frames, times=None):
    CLIPS[name] = (fps, loop, frames, times or [1.0] * len(frames))


def wave(i, n, size=1.0, shift=0.0):
    return size * math.sin(math.tau * (i / n + shift))


def build():
    r = round
    # --- standing
    idle = []
    for i in range(8):
        breath = (0, 0, 0, 1, 1, 1, 1, 0)[i]
        idle.append(pose(y=0, neck=(CX, GROUND - 17 + breath), phase=i * 0.5,
                         hand=(10, -11), flame=i // 2,
                         tail=((-5, 1), (-8, 3 + (i > 3)), (-11, 5 + r(wave(i, 8)))), tip=((-3, -2), (-6, -1 + breath))))
    clip("idle", 8, True, idle)

    def gait(n, stride, lift, bob, lean, blow, hem, mood, run):
        out = []
        for i in range(n):
            feet = []
            for side in (0.5, 0.0):
                p = (i / n + side) % 1.0
                if p < 0.5:      # planted, sliding back under the body
                    fx_, fy, tilt = stride * (1 - 4 * p), 0, 0
                else:            # swinging forward
                    q = (p - 0.5) * 2
                    fx_, fy, tilt = stride * (-1 + 2 * q), -lift * math.sin(math.pi * q), 1 if q < 0.5 else -1
                feet.append((r(fx_ - 1), r(fy), tilt))
            up = -abs(math.sin(math.tau * i / n)) * bob
            puffs = dust(-9, i % (n // 2)) if run else []
            out.append(pose(y=r(up), lean=lean, feet=feet, hem=(hem + r(wave(i, n, 1)), -1), phase=i * math.tau / n, mood=mood,
                            tail=((-6, -blow), (-11, r(wave(i, n, 1.4)) - blow), (-16, r(wave(i, n, 2, -0.2)) + 1 - blow)),
                            tip=((-4, -1), (-7 - run, r(wave(i, n, 1, 0.1))), (-9 - run, 1 + r(wave(i, n, 1))))[:2 + run],
                            hand=(10 + run * 2, -11 - run + r(wave(i, n, 1, 0.25))), swing=r(wave(i, n, 1)) - run, flame=i, fx=puffs))
        return out
    clip("walk", 12, True, gait(8, 5, 3, 2, 1, -3, -1, "open", 0))
    clip("run", 14, True, gait(8, 8, 5, 3, 4, 2, -5, "open", 1))

    # --- air. The game picks jump and apex frames by vertical speed, so each is one point on the arc
    # and its neighbours must join up. The boots stay tucked just under the hem throughout.
    clip("jump", 12, False, [
        pose(y=0, neck=(CX + 2, GROUND - 20), feet=((-6, 0, 1), (-1, 0, 1)), width=(4.2, 7.0), hem=(-2, 0), hand=(9, -18), free=(-7, 9),
             tail=((-4, 4), (-6, 9), (-8, 14)), tip=((-3, 1), (-5, 4)), phase=0.5, mood="fierce", fx=dust(-10, 0) + dust(8, 0)),
        pose(y=-1, neck=(CX + 2, GROUND - 21), feet=((-7, -1, 1), (-1, -1, 1)), width=(4.2, 7.0), hem=(-2, 0), hand=(10, -18), free=(-7, 9),
             tail=((-4, 4), (-7, 9), (-9, 14)), tip=((-3, 1), (-6, 4)), phase=1.2, flame=1),
        pose(y=-2, neck=(CX + 2, GROUND - 21), feet=((-7, -2, 1), (0, -3, 1)), width=(4.3, 7.6), hem=(-2, 0), hand=(10, -17), free=(-8, 8),
             tail=((-5, 3), (-8, 7), (-11, 11)), tip=((-3, 0), (-6, 3)), phase=1.9),
        pose(y=-3, neck=(CX + 1, GROUND - 21), feet=((-7, -3, 1), (1, -4, 0)), width=(4.4, 8.2), hem=(-2, 0), hand=(11, -16), free=(-8, 7),
             tail=((-5, 2), (-9, 5), (-13, 8)), tip=((-3, 0), (-6, 2)), phase=2.6, flame=1),
    ])
    clip("apex", 12, False, [
        pose(y=-3, neck=(CX + 1, GROUND - 21), feet=((-6, -3, 1), (1, -5, 0)), width=(4.5, 8.8), hem=(-1, 0), hand=(11, -15), free=(-9, 6),
             tail=((-5, 1), (-10, 3), (-14, 5)), tip=((-4, -1), (-7, 0)), phase=3.2),
        pose(y=-3, neck=(CX + 1, GROUND - 20), feet=((-6, -3, 1), (2, -5, 0)), width=(4.6, 9.4), hem=(-1, 0), hand=(11, -15), free=(-9, 5), mood="wide",
             tail=((-5, 0), (-10, 1), (-15, 1)), tip=((-4, -1), (-7, -1)), phase=3.8, flame=1),
        pose(y=-3, neck=(CX + 1, GROUND - 20), feet=((-6, -3, 0), (2, -4, 0)), width=(4.7, 10), hem=(-1, 0), hand=(11, -16), free=(-10, 3), mood="wide",
             tail=((-5, -2), (-10, -3), (-14, -4)), tip=((-4, -2), (-7, -3)), phase=4.4),
        pose(y=-3, neck=(CX + 1, GROUND - 20), feet=((-6, -3, 0), (2, -4, 0)), width=(4.7, 10.4), hem=(-1, -1), hand=(11, -17), free=(-10, 1), mood="wide",
             tail=((-5, -4), (-9, -7), (-12, -10)), tip=((-3, -3), (-6, -5)), phase=5.0, flame=1),
    ])
    clip("fall", 12, True, [
        pose(y=-3, neck=(CX + 1, GROUND - 20), feet=((-6, -3 + r(wave(k, 6, 1)), 0), (2, -3 - r(wave(k, 6, 1)), 0)),
             width=(4.8, 10.6 + wave(k, 6, 0.8)), hem=(-1, -1), hand=(11, -18 + r(wave(k, 6, 0.6, 0.3))), free=(-10, r(wave(k, 6, 1))),
             mood="wide", flame=k, phase=5.6 + k * math.tau / 6, tatter=3,
             tail=((-5, -5), (-8 + r(wave(k, 6, 1)), -9), (-10 + r(wave(k, 6, 1.8, -0.2)), -14)), tip=((-3, -3), (-5 + r(wave(k, 6, 0.8)), -7))) for k in range(6)])
    clip("land", 24, False, [
        pose(y=3, neck=(CX + 1, GROUND - 13), feet=((-8, 0, 0), (5, 0, 0)), width=(6, 11.6), hand=(12, -10), free=(-10, 6), mood="half", tail=((-5, -3), (-9, -6), (-12, -8)), tip=((-3, -2), (-6, -4)),
             fx=dust(-13, 0) + dust(12, 0)),
        pose(y=2, neck=(CX + 1, GROUND - 15), feet=((-7, 0, 0), (4, 0, 0)), width=(5.4, 10.4), hand=(11, -11), tail=((-5, 0), (-10, -1), (-13, 0)), tip=((-4, 0), (-7, 1)),
             fx=dust(-15, 1) + dust(15, 1)),
        pose(y=0, neck=(CX, GROUND - 17), hand=(10, -11), tail=((-5, 2), (-8, 4), (-11, 7)), fx=dust(-16, 2) + dust(17, 2), flame=1),
    ])

    # --- a level burst: the body stretches flat and the scarf becomes the trail
    clip("dash", 16, False, [pose(y=-1, neck=(CX + 6 - (k == 2), GROUND - 13 - (k == 2)), head=(1, 1), mood="fierce", feet=((-15 + k, -4, 1), (-9 + k, -2, 1)),
              spine=[(CX + 5, GROUND - 13), (CX - 4, GROUND - 10), (CX - 15 + k * 2, GROUND - 8 + k)], width=(5, 5.5 + k), phase=k * 1.8, opening=False,
              hand=(9, -13), swing=-2, flame=k, tail=((-9, -3), (-17, -4 + k), (-25 + k * 2, -3 + k)), tip=((-5, 1), (-10, 2), (-13, 2 + k)),
              fx=[(-28 + k * 3, -16, "C"), (-24, -5 - k, "L"), (-20 - k * 2, -20, "o")], tatter=3) for k in range(3)], [1, 1, 1])

    # --- work with the hands
    def shove(i, front):
        p = i / 6
        d = 1 if front else -1
        feet = [(r(wave(i, 6, 5, s)) * d + (-3 if front else 2), -r(max(0, math.cos(math.tau * (p + s))) * 2), 0) for s in (0.5, 0.0)]
        return pose(y=1, lean=5 if front else -3, feet=feet, hem=(-3 if front else 3, 0), hand=(12, -11 + r(abs(wave(i, 6, 1)))),
                    held=None, mood="fierce" if front else "open", phase=i, flame=i // 2, swing=1 if front else 2,
                    tail=((-5, 1), (-9, 3 + r(wave(i, 6))), (-12, 6)))
    clip("push", 9, True, [shove(i, True) for i in range(6)])
    clip("pull", 9, True, [shove(i, False) for i in range(6)])
    clip("interact", 10, False, [
        pose(lean=1, hand=(12, -14)), pose(lean=3, hand=(14, -17), mood="wide", flame=1),
        pose(lean=4, hand=(15, -19), mood="wide", tail=((-5, 1), (-9, 2), (-13, 3))), pose(lean=1, hand=(12, -14), flame=1)])
    clip("look_up", 8, True, [pose(neck=(CX - 1, GROUND - 17), head=(-1, 0), look=1, hand=(11, -20 - k), flame=k, mood="wide", tip=((-3, 1), (-5, 4)),
                                   tail=((-5, 1), (-8, 4), (-10, 7 + k))) for k in (0, 1)], [2, 2])
    clip("look_down", 8, True, [pose(y=1, neck=(CX + 2, GROUND - 14), head=(1, 2), look=1, hand=(12, -7 + k), flame=k, tip=((-4, -2), (-7, -3)),
                                     tail=((-5, 1), (-8, 3), (-11, 6 + k))) for k in (0, 1)], [2, 2])
    clip("heal", 10, True, [pose(y=1, neck=(CX, GROUND - 14), mood="shut", hand=(8, -9), swing=0, flame=i, phase=i * 0.8,
                                 tail=((-5, -1), (-9, -1 + r(wave(i, 6))), (-12, 1)),
                                 fx=[(a, -((i * 4 + b) % 30) - 4, "Y" if (i + b) % 2 else "F") for a, b in ((-13, 3), (-8, 17), (3, 25), (14, 9), (17, 21))]) for i in range(6)])

    # --- the hook as a weapon. The pole leads the glowing arc, which is its own sprite.
    clip("attack_side", 10, False, [
        pose(lean=-2, back_hook=False, held=(-6, -14, 140), hand=(10, -11), mood="fierce", tail=((-4, 1), (-7, 4), (-9, 8))),
        pose(lean=5, hem=(-3, 0), feet=((-9, 0, 1), (5, 0, 0)), back_hook=False, held=(7, -13, 12, 12), hand=(4, -7), mood="fierce", flame=1, tail=((-6, -2), (-12, -3), (-17, -2)), tip=((-5, 0), (-9, 1))),
        pose(lean=5, hem=(-3, 0), feet=((-9, 0, 0), (5, 0, 0)), back_hook=False, held=(8, -11, -20, 11), hand=(4, -7), mood="fierce", tail=((-6, -1), (-12, 0), (-16, 2)), tip=((-4, 0), (-8, 1))),
        pose(lean=2, hem=(-1, 0), feet=((-7, 0, 0), (3, 0, 0)), back_hook=False, held=(6, -11, -35, 9), hand=(9, -11), flame=1),
    ], [0.4, 0.45, 0.4, 0.35])
    clip("slash_up", 10, False, [
        pose(y=2, neck=(CX, GROUND - 14), back_hook=False, held=(7, -10, -20, 9), hand=(9, -9), mood="fierce"),
        pose(y=-1, neck=(CX + 1, GROUND - 18), back_hook=False, held=(7, -21, 82, 17), hand=(9, -9), mood="fierce", flame=1, width=(4.4, 8), tail=((-4, 3), (-7, 8), (-8, 12))),
        pose(y=0, back_hook=False, held=(7, -21, 100, 14), hand=(10, -11), mood="fierce", tail=((-5, 2), (-8, 6), (-9, 10))),
    ], [0.4, 0.7, 0.5])
    clip("slash_down", 10, False, [
        pose(y=-1, neck=(CX, GROUND - 18), back_hook=False, held=(5, -20, 60, 13), hand=(9, -13), mood="fierce"),
        pose(y=0, neck=(CX + 2, GROUND - 16), head=(1, 1), back_hook=False, held=(7, -11, -62, 11), hand=(5, -16), mood="fierce", feet=((-7, -2, 1), (0, -3, 0)), tail=((-5, -4), (-8, -9), (-10, -13))),
        pose(y=0, neck=(CX + 2, GROUND - 16), head=(1, 1), back_hook=False, held=(6, -10, -80, 10), hand=(5, -16), mood="fierce", flame=1, feet=((-7, -2, 1), (0, -3, 0)), tail=((-5, -3), (-9, -7), (-12, -10))),
        pose(y=0, back_hook=False, held=(5, -10, -60, 10), hand=(10, -13), feet=((-6, -1, 1), (2, 0, 0))),
    ], [0.4, 0.3, 0.45, 0.45])
    clip("pogo", 12, False, [
        pose(y=1, neck=(CX + 1, GROUND - 14), back_hook=False, held=(5, -9, -85, 7), hand=(9, -14), mood="wide", feet=((-7, -4, 1), (3, -5, 0)), width=(5, 10.5), tail=((-5, -4), (-8, -9), (-9, -13))),
        pose(y=-4, back_hook=False, held=(5, -9, -75, 9), hand=(11, -16), mood="wide", feet=((-5, -4, 1), (3, -5, 0)), width=(4.2, 7), tail=((-4, 3), (-7, 8), (-8, 12)), flame=1),
        pose(y=-4, back_hook=False, held=(6, -11, -20, 12), hand=(10, -16), feet=((-6, -5, 1), (3, -6, 0)), width=(4.4, 8), tail=((-4, 3), (-7, 7), (-9, 11))),
        pose(y=-3, back_hook=False, held=(4, -15, 60, 11), hand=(11, -16), feet=((-5, -3, 1), (3, -5, 0)), tail=((-5, 1), (-8, 4), (-10, 8)), flame=1),
        pose(y=-3, feet=((-4, -2, 1), (3, -4, 0)), hand=(12, -16), tail=((-5, -1), (-9, -2), (-12, -1))),
    ])
    # The special: the lantern drawn back, then thrust out as its fire leaves it. Released on frame 2.
    clip("cast", 10, False, [
        pose(y=1, lean=-2, hand=(4, -14), free=(-8, 6), mood="shut", tail=((-4, 1), (-7, 4), (-9, 8))),
        pose(y=2, lean=-3, feet=((-7, 0, 0), (4, 0, 0)), hand=(2, -15), free=(-9, 5), mood="fierce", flame=1, fx=((2, -34, "Y"), (14, -26, "F"), (10, -36, "o"))),
        pose(lean=5, hem=(-3, 0), feet=((-10, 0, 1), (6, 0, 0)), hand=(14, -16), free=(-9, 3), mood="fierce", tail=((-6, -3), (-12, -5), (-17, -4)), tip=((-5, 0), (-9, 0))),
        pose(lean=4, hem=(-2, 0), feet=((-9, 0, 0), (5, 0, 0)), hand=(13, -15), free=(-9, 5), mood="fierce", flame=1, tail=((-6, -1), (-12, -1), (-16, 1)), tip=((-4, 0), (-8, 1))),
        pose(lean=1, hand=(11, -12)),
    ], [0.6, 0.7, 1.2, 0.8, 0.4])

    # --- being hurt
    hit = pose(x=-1, neck=(CX - 4, GROUND - 16), hem=(4, 0), feet=((-2, -1, -1), (6, -2, -1)), mood="hurt", hand=(12, -17), swing=2, tail=((3, 3), (10, 2), (16, 4)), tip=((-1, -3), (2, -5)))
    flash = hit.copy()
    for yy in range(CELL):
        for xx in range(CELL):
            q = flash.getpixel((xx, yy))
            if q[3] and q[:3] != RGB["K"][:3]:
                flash.putpixel((xx, yy), tuple((v + 2 * 246) // 3 for v in q[:3]) + (255,))
    clip("hurt", 10, False, [flash, hit,
        pose(y=2, neck=(CX - 2, GROUND - 14), hem=(2, 0), mood="hurt", feet=((-6, 0, 0), (4, 0, 0)), hand=(11, -11), swing=-1, tail=((-4, 0), (-8, 0), (-11, 3)), flame=1),
        pose(y=1, neck=(CX, GROUND - 16), mood="shut", hand=(11, -12))])
    # --- dying: knocked back, down on the knees, the lantern set down, and then its flame goes out.
    def set_down(im, x, rows, y=0):
        """The lantern on the ground by itself, once the hand has let go of it."""
        for q, row in enumerate(rows):
            for w, c in enumerate(row):
                if c != ".":
                    im.putpixel((CX + x + w, GROUND - 7 + q + y), RGB[c])
        return im

    def smoke(k):
        """What the wick gives off after the flame: a thread that climbs and thins."""
        return [(16 + r(1.6 * math.sin(j * 0.9 + k)), -9 - j * 2 - k * 2, "u" if j % 2 else "g") for j in range(max(0, 5 - abs(k - 3)))]

    def kneel(drop, bow, mood, **more):
        """On the knees. drop lowers the shoulders and bow tips the hood forward over them."""
        neck = (CX + 1 + bow, GROUND - 14 + drop)
        return pose(neck=neck, head=(bow, min(bow, 2)), mood=mood, feet=((-9, 0, 0), (-6, 0, 0)), width=(5.4, 11), spine=[neck, (CX - 1, GROUND - 8 + drop // 2), (CX - 2, GROUND - 2)],
                    opening=False, back_hook=False, **more)

    down = [flash, hit,
            pose(x=-2, y=1, neck=(CX - 4, GROUND - 15), hem=(2, 0), mood="hurt", feet=((-9, 0, 0), (3, 0, 0)), hand=(12, -10), swing=1, back_hook=False, tail=((-4, 1), (-8, 2), (-11, 5))),
            kneel(0, 0, "hurt", hand=(12, -8), tail=((-5, -4), (-8, -8), (-10, -12)), tip=((-3, -3), (-5, -6)), fx=dust(-13, 0) + dust(11, 0)),
            kneel(1, 1, "half", hand=(12, -7), flame=1, tail=((-5, 0), (-9, 0), (-13, 2)), tip=((-4, -1), (-7, 0)), fx=dust(-15, 1) + dust(13, 1))]
    still = dict(arm=False, tail=((-5, 2), (-8, 6), (-11, 9)), tip=((-4, 0), (-7, 3)))
    down += [set_down(kneel(1, 1, "half", **still), 14, LANTERN), set_down(kneel(1, 2, "half", **still), 14, LANTERN_LOW),
             set_down(kneel(2, 2, "shut", **still), 14, LANTERN_LOW), set_down(kneel(2, 2, "shut", fx=smoke(0), **still), 14, LANTERN_OUT)]
    # Nobody is left inside: the hood sinks into the cloth, and what he was made of drifts off as embers.
    for k in range(6):
        sink = (1, 3, 6, 9, 11, 12)[k]
        neck = (CX + 3, GROUND - 12 + sink)
        im = pose(neck=neck, head=(2, 2), mood="shut", feet=(), width=(6 + k * 0.8, 11 + k * 0.7), spine=[neck, (CX - 2, GROUND - 6 + sink // 3), (CX - 5, GROUND - 2)],
                  opening=False, back_hook=False, arm=False, tail=((-5, 1), (-10, min(3, 11 - sink)), (-15, min(4, 11 - sink))), tip=((-4, 0), (-8, 1)))
        for yy in range(GROUND, CELL):
            for xx in range(CELL):
                im.putpixel((xx, yy), (0, 0, 0, 0))
        if k > 1:
            im.info.pop("eyes")
        set_down(im, 14, LANTERN_OUT)
        f = Frame()
        f.im.paste(im)
        for a, b, c in smoke(k + 1):
            f.put(CX + a, GROUND + b, c)
        for j, (a, b) in enumerate(((-10, 6), (-5, 12), (0, 9), (5, 15), (9, 7), (-2, 18), (-13, 11))):
            rise = k * 5 + b - 6
            if rise > 6 and rise < 34 and (j + k) % 4:
                f.put(CX + a + r(2 * math.sin(rise * 0.4 + j)), GROUND - rise, "Y" if rise < 16 else "F" if rise < 25 else "o")
        f.im.info.update(im.info)
        down.append(f.im)
    clip("death", 10, False, down, [0.5, 1.0, 1.1, 0.9, 1.4, 1.6, 1.4, 1.6, 2.2, 1.0, 1.0, 1.0, 1.1, 1.2, 1.6])

    # --- waking at the lamp: embers come in from all round, knit him from the knees up, and he stands.
    def knit(im, top, glow):
        """Only what lies below top is there yet. Its upper edge still burns."""
        f = Frame()
        for yy in range(CELL):
            for xx in range(CELL):
                q = im.getpixel((xx, yy))
                edge = top + 2.4 * math.sin(xx * 1.9)
                if q[3] and yy > edge:
                    f.px[xx, yy] = RGB["Y"] if yy < edge + glow * 0.4 else RGB["F"] if yy < edge + glow and (xx + yy) % 2 else q
        return f

    def gather(f, near, count, spin):
        """Embers falling inward to the chest. near runs from 0, far off, to 1, home."""
        for j in range(count):
            a, d = math.tau * j / count + spin + near * 1.8, (27 - (j % 3) * 5) * (1 - near) + 3
            x, y = CX + d * math.cos(a), GROUND - 14 + d * 0.95 * math.sin(a)
            if y < GROUND:
                f.put(x, y, "Y" if near > 0.5 else "F" if j % 2 else "o")
                f.put(x + 1.5 * math.cos(a), y + 1.5 * math.sin(a), "o")

    rest = dict(hand=(11, -8), tail=((-5, 2), (-8, 6), (-11, 9)), tip=((-4, 0), (-7, 3)))
    asleep = kneel(1, 1, "shut", **rest)
    wake = []
    for k in range(4):
        f = Frame()
        gather(f, k / 4.5, 9 + k, 0.0)
        wake.append(f.im)
    for k in range(5):
        f = knit(asleep, GROUND - (4, 11, 18, 25, 40)[k], (4, 4, 4, 3, 0)[k])
        gather(f, 0.35 + k * 0.13, (9, 8, 6, 4, 0)[k], 1.1)
        if k >= 3:
            f.im.info["eyes"] = asleep.info["eyes"]
        wake.append(f.im)
    wake += [
        kneel(1, 1, "shut", flame=1, **rest),
        kneel(1, 1, "half", **rest),
        kneel(0, 0, "open", hand=(12, -9), flame=1, tail=((-5, 2), (-8, 5), (-11, 8)), tip=((-3, -1), (-6, 1))),
        pose(y=2, neck=(CX + 3, GROUND - 14), feet=((-7, 0, 1), (3, 0, 0)), width=(5.2, 10), hand=(11, -10), tail=((-4, 3), (-7, 8), (-8, 12)), tip=((-3, 1), (-5, 4))),
        pose(y=0, neck=(CX, GROUND - 18), mood="wide", width=(4.4, 8.4), hand=(11, -15), flame=1, tail=((-4, 3), (-7, 7), (-9, 11)), tip=((-3, 0), (-6, 3))),
        pose(neck=(CX, GROUND - 16), mood="open", hand=(10, -11), tail=((-6, -1), (-10, 0), (-13, 3)), tip=((-3, -3), (-6, -3))),
        pose(mood="open", hand=(10, -11), flame=1)]
    clip("respawn", 10, False, wake, [1.0, 0.9, 0.8, 0.7, 0.8, 0.8, 0.8, 0.8, 0.7, 2.4, 1.8, 1.6, 0.8, 0.9, 0.8, 0.6])

    # --- in water the head stays level and the cloak streams from it
    N = 8

    def stream(i, points, size, lag=0.16):
        """Points along loose cloth, each a beat behind the one before: the wave runs down it."""
        return [(a, b + size * (0.35 + 0.65 * j / len(points)) * math.sin(math.tau * (i / N - lag * (j + 1)))) for j, (a, b) in enumerate(points)]

    def bubbles(i, x, y):
        """Shed low on the body: at the surface the head is in the air, and bubbles are not."""
        return [(x - k * 3 - (i + k * 3) % N, y - (i + k * 3) % N, "t") for k in range(2)]

    # A crawl: the free arm reaches, pulls under and comes back over, and the body surges on the pull.
    crawl = []
    for i in range(N):
        a = math.tau * i / N
        neck = (CX + 7 + r(1.6 * math.sin(a - 0.9)), GROUND - 22 + r(math.sin(a + 0.6)))
        crawl.append(pose(neck=neck, spine=[neck, *[(CX + x, GROUND + y) for x, y in stream(i, [(1, -21), (-7, -19), (-15, -18)], 3.0)]], width=(4.8, 6.4),
                          feet=((-18, -15 + r(2.4 * math.sin(a - 2.2)), 1), (-17, -15 - r(2.4 * math.sin(a - 2.2)), 1)),
                          free=(2 + r(8 * math.cos(a)), 4 + r(5.5 * math.sin(a))), hand=(12, -17 + r(math.sin(a + 1.5))), swing=-1 if math.sin(a - 0.9) > 0 else 0,
                          opening=False, sunk=True, back_hook=False, phase=a, flame=i // 2, tatter=3.4,
                          tail=stream(i, [(-8, -4), (-15, -5), (-22, -4)], 2.8), tip=((-4, 0), (-8, 1 + r(math.sin(a - 1)))), fx=bubbles(i, 4, -5)))
    clip("swim", 12, True, crawl)

    # Treading water: the cloak opens and closes like a bell, the legs pedal, the hand sculls.
    tread = []
    for i in range(N):
        a = math.tau * i / N
        bell = math.sin(a)
        neck = (CX + 1, GROUND - 20 - r(1.5 * math.sin(a - 0.8)))
        tread.append(pose(neck=neck, spine=[neck, (CX, GROUND - 13), (CX - 1 + math.sin(a - 1), GROUND - 6 - 1.6 * bell)], width=(4.6, 9.2 + 2.0 * bell),
                          feet=((-5 + r(1.4 * math.cos(a)), -4 + r(1.4 * math.sin(a) - bell), 1), (1 - r(1.4 * math.cos(a)), -4 - r(1.4 * math.sin(a) + bell), 0)),
                          free=(-10 - r(1.5 * bell), 6 - r(2.5 * bell)), hand=(12, -14 - r(1.4 * math.sin(a - 0.6))), opening=False, sunk=True, phase=a, flame=i // 2, tatter=3.2,
                          tail=stream(i, [(-6, -1), (-11, -1), (-16, -2)], 3.0), tip=((-3, -2), (-6, -3 + r(math.sin(a - 1)))), fx=bubbles(i, 12, 4)))
    clip("swim_idle", 8, True, tread)

    # Rising: gather, then one long squeeze. Knees and cloak open together and snap shut.
    rise = []
    for i in range(N):
        gather = (0.15, 0.6, 1.0, 0.8, 0.3, 0.0, 0.0, 0.0)[i]
        a = math.tau * i / N
        neck = (CX + 4, GROUND - 25 - r(2 * (1 - gather)))
        rise.append(pose(neck=neck, spine=[neck, (CX + 1, GROUND - 17), (CX - 5, GROUND - 6 - 4 * gather)], width=(4.4, 5.4 + 4.4 * gather),
                         feet=((-10 - r(1 * gather), -4 - r(4 * gather), 1), (-6 + r(3 * gather), -3 - r(4 * gather), 1)),
                         free=(-6 + r(3 * gather), 11 - r(17 * gather)), hand=(10, -25 + r(2 * gather)), opening=False, sunk=True, phase=a, flame=i // 2, tatter=3.2, mood="wide",
                         tail=stream(i, [(-5, 4), (-9, 9), (-13, 14)], 1.8), tip=((-3, 1), (-5, 5)), fx=bubbles(i, 8, 5)))
    clip("swim_up", 12, True, rise)

    # Diving: the lantern leads and one wave runs from the shoulders out through the boots.
    dive = []
    for i in range(N):
        a = math.tau * i / N
        neck = (CX + 5 + r(math.sin(a)), GROUND - 14 + r(math.sin(a + 0.8)))
        cloth = [(CX + 1, GROUND - 20), (CX - 5, GROUND - 27), (CX - 12, GROUND - 34)]
        cloth = [(x + 2.4 * (j + 1) / 3 * math.sin(a - 0.9 * (j + 1)), y - 1.6 * (j + 1) / 3 * math.sin(a - 0.9 * (j + 1))) for j, (x, y) in enumerate(cloth)]
        kick = 3 * math.sin(a - 3.4)
        dive.append(pose(neck=neck, spine=[neck, *cloth], width=(4.8, 6.0), feet=((-15 + r(kick * 0.4), -31 - r(kick * 0.4), 1), (-11 - r(kick * 0.4), -33 + r(kick * 0.4), 1)),
                         free=(-7 + r(math.sin(a)), -5 - r(math.sin(a))), hand=(10, -9 + r(math.sin(a + 1))), opening=False, sunk=True, back_hook=False, phase=a, flame=i // 2, tatter=3.2, mood="fierce",
                         tail=stream(i, [(-6, -7), (-11, -12), (-17, -15)], 2.4), tip=((-4, -3), (-7, -7)), fx=bubbles(i, 18, -2)))
    clip("swim_down", 12, True, dive)
    # Upright to level, played backwards for level to upright, so the body tips over instead of snapping.
    clip("swim_lean", 24, False, [
        pose(neck=(CX + 3, GROUND - 21), spine=[(CX + 3, GROUND - 21), (CX, GROUND - 15), (CX - 6, GROUND - 9)], width=(4.6, 8.4), feet=((-11, -7, 1), (-6, -6, 1)),
             free=(-5, 8), hand=(12, -15), opening=False, sunk=True, phase=1, tatter=3.2, tail=((-6, 0), (-11, 1), (-16, 2)), tip=((-3, -1), (-7, -1))),
        pose(neck=(CX + 5, GROUND - 22), spine=[(CX + 5, GROUND - 22), (CX - 1, GROUND - 18), (CX - 11, GROUND - 14)], width=(4.7, 7.2), feet=((-15, -11, 1), (-12, -10, 1)),
             free=(3, 9), hand=(12, -16), opening=False, sunk=True, phase=2, flame=1, tatter=3.2, back_hook=False, tail=((-7, -2), (-13, -2), (-19, -1)), tip=((-4, 0), (-8, 0))),
    ])
    clip("water_exit", 10, False, [
        pose(y=7, neck=(CX + 5, GROUND - 8), feet=((-8, 0, 0), (0, 0, 0)), width=(6, 10), hand=(9, -13), mood="shut", tail=((-5, 1), (-8, 3), (-10, 5)), fx=[(-14, -3, "t"), (15, -2, "t"), (-10, -9, "t")]),
        pose(y=5, neck=(CX + 4, GROUND - 11), feet=((-8, 0, 1), (2, 0, 0)), width=(5.6, 10), hand=(10, -13), tail=((-5, 1), (-8, 4), (-9, 7)), fx=[(-13, -1, "t"), (12, -5, "t")]),
        pose(y=2, neck=(CX + 3, GROUND - 14), feet=((-7, 0, 1), (3, 0, 0)), hand=(10, -11), tail=((-5, 2), (-8, 5), (-9, 9)), fx=[(-11, -2, "t")], flame=1),
        pose(y=1, neck=(CX - 1, GROUND - 16), mood="shut", hand=(11, -12), tail=((-6, 0), (-11, 1), (-14, 0)), fx=[(-15, -17, "t"), (13, -28, "t"), (-12, -30, "t")]),
        pose(hand=(10, -11)),
    ])


def write():
    OUT.mkdir(parents=True, exist_ok=True)
    text = ['[gd_resource type="SpriteFrames" format=3 uid="uid://b0vqm8vwpsyi"]\n']
    for name, (_, _, frames, _) in CLIPS.items():
        strip = Image.new("RGBA", (CELL * len(frames), CELL), (0, 0, 0, 0))
        for i, im in enumerate(frames):
            strip.paste(im, (i * CELL, 0))
        strip.save(OUT / f"{name}.png")
        text.append(f'[ext_resource type="Texture2D" path="res://{(OUT / name).as_posix()}.png" id="{name}"]')
    text.append("")
    for name, (_, _, frames, _) in CLIPS.items():
        for i in range(len(frames)):
            text.append(f'[sub_resource type="AtlasTexture" id="{name}_{i + 1}"]\natlas = ExtResource("{name}")\n'
                        f'region = Rect2({i * CELL}, 0, {CELL}, {CELL})\nfilter_clip = true\n')
    eye_sheet().save(OUT / "eyes.png")
    marks = ",\n".join(f'&"{name}": [' + ", ".join("Vector3i(%d, %d, %d)" % im.info.get("eyes", (0, 0, -1)) for im in clip_[2]) + "]"
                       for name, clip_ in CLIPS.items())
    rows = []
    for name, (fps, loop, frames, times) in CLIPS.items():
        cells = ", ".join(f'{{\n"duration": {float(t)},\n"texture": SubResource("{name}_{i + 1}")\n}}' for i, t in enumerate(times))
        rows.append(f'{{\n"frames": [{cells}],\n"loop": {int(loop)},\n"name": &"{name}",\n"speed": {float(fps)}\n}}')
    text.append("[resource]\nanimations = [" + ", ".join(rows) + "]\nmetadata/eyes = {\n" + marks + "\n}\n")
    FRAMES.write_text("\n".join(text), encoding="utf-8", newline="\n")


if __name__ == "__main__":
    build()
    write()
    print(len(CLIPS), "clips,", sum(len(c[2]) for c in CLIPS.values()), "frames")
