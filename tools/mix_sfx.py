"""Builds the game's effects out of clean, modern CC0 recordings.

Run from the project root, in a virtual environment with numpy, scipy and soundfile (needs curl):
    python tools/mix_sfx.py               # fetches the recordings once, then builds every effect
    python tools/mix_sfx.py tide boss_    # only the files whose names start like this

Where each recording comes from is in tools/sfx_sources.json; credits are in docs/CREDITS.md.
The rule here is few layers: one recording that says what it is, perhaps one more for weight or
sparkle, and a little of the hall. Nothing is distorted. Piling up more than that turns to mud.
"""
import json, pathlib, subprocess, sys, urllib.parse
from concurrent.futures import ProcessPoolExecutor
from functools import lru_cache
import numpy as np
import soundfile as sf
from scipy.signal import butter, fftconvolve, resample as fft_resample, resample_poly, sosfiltfilt

SR = 48000
OUT = pathlib.Path("assets/audio/sfx")
RAW = pathlib.Path(".ohmygame/local/sources/cc0")
SOURCES = json.loads(pathlib.Path("tools/sfx_sources.json").read_text(encoding="utf-8"))


def raw_path(name):
    return RAW / f"{name}{pathlib.PurePosixPath(SOURCES[name]).suffix}"


def fetch():
    wanted = [f'url = "{urllib.parse.quote(url, safe=":/")}"\noutput = "{raw_path(name).as_posix()}"\n' for name, url in SOURCES.items() if not raw_path(name).exists()]
    if wanted:
        RAW.mkdir(parents=True, exist_ok=True)
        config = RAW / "fetch.cfg"
        config.write_text("".join(wanted), encoding="utf-8")
        subprocess.run(["curl", "-fsSL", "--parallel", "--parallel-max", "8", "--retry", "3", "-K", str(config)], check=True)


# ---------------------------------------------------------------- tools

def secs(seconds):
    return np.arange(int(seconds * SR)) / SR


def filt(x, kind, freq, order=2):
    return sosfiltfilt(butter(order, freq, kind, fs=SR, output="sos"), x)


def low(x, freq, order=1):
    return filt(x, "low", freq, order)


def high(x, freq, order=1):
    return filt(x, "high", freq, order)


@lru_cache(maxsize=200)
def load(name):
    """A recording as it is, in mono, without the silence before it."""
    x, rate = sf.read(raw_path(name), always_2d=True)
    x = x.mean(1)
    if rate != SR:
        x = resample_poly(x, SR // 100, rate // 100) if rate % 100 == 0 else fft_resample(x, int(len(x) * SR / rate))
    x = filt(x, "high", 30)
    x /= np.abs(x).max()
    first = np.argmax(np.abs(x) > 0.02)
    return x[max(first - int(0.002 * SR), 0):]


def snd(name, speed=1.0, seconds=None, start=0.0, rise=0.0, fall=None):
    """A recording at another speed (slower is lower and bigger), or only a stretch of it."""
    x = load(name)[int(start * SR):]
    if seconds is not None:
        x = x[: int(seconds * speed * SR)]
    if speed != 1.0:
        # Room at the end, or the resampling would wrap the tail round onto the attack.
        pad = np.concatenate([x, np.zeros(2400)])
        x = fft_resample(pad, int(len(pad) / speed))
    x = x.copy()
    edge = max(int(rise * SR), int(0.001 * SR))
    x[:edge] *= np.sin(np.linspace(0, np.pi / 2, edge)) ** 2
    out = min(int((0.02 if fall is None else fall) * SR), len(x))
    x[-out:] *= np.cos(np.linspace(0, np.pi / 2, out)) ** 2
    return x / np.abs(x).max()


def thump(start, end, seconds, decay):
    """A soft weight under a blow: felt more than heard."""
    t = secs(seconds)
    phase = 2 * np.pi * np.cumsum(end + (start - end) * np.exp(-t * 18)) / SR
    return np.sin(phase) * np.exp(-t * decay) * np.clip(t / 0.004, 0, 1) * np.clip((seconds - t) / 0.05, 0, 1)


def bells(notes, apart, decay=2.2, gains=None):
    """Small soft bells: (frequency, ...) one after another."""
    out = np.zeros(int((len(notes) * apart + 3.5 / decay * 1.6) * SR))
    for k, freq in enumerate(notes):
        t = secs(len(out) / SR - k * apart - 0.01)
        tone = sum(g * np.sin(2 * np.pi * freq * r * t) * np.exp(-t * decay * d) for r, g, d in ((1, 1, 1), (2.0, 0.28, 1.8), (3.01, 0.12, 2.8), (5.4, 0.05, 5)))
        i = int(k * apart * SR)
        out[i: i + len(t)] += tone * np.clip(t / 0.006, 0, 1) * (gains[k] if gains else 1)
    n = int(0.3 * SR)
    out[-n:] *= np.linspace(1, 0, n)
    return out / np.abs(out).max()


def drone(freqs, seconds, rise, fall, bend=1.0):
    """A held, breathing tone. Bend is how far it has glided by its end."""
    t = secs(seconds)
    glide = np.cumsum(1 + (bend - 1) * (t / seconds) ** 1.5) / SR
    x = sum(np.sin(2 * np.pi * f * glide * (1 + d)) for f in freqs for d in (-0.0016, 0.0016))
    env = np.sin(np.clip(t / rise, 0, 1) * np.pi / 2) ** 2 * np.sin(np.clip((seconds - t) / fall, 0, 1) * np.pi / 2) ** 2
    return x / np.abs(x).max() * env


@lru_cache(maxsize=8)
def hall(seconds, dark, seed):
    """The echo of a stone room: dense, dark and smooth."""
    t = secs(seconds)
    rng = np.random.default_rng(seed)
    x = low(rng.standard_normal(len(t)), dark, 2) * np.exp(-t * 6.9 / seconds) * np.clip((t - 0.012) / 0.03, 0, 1)
    x = high(x, 180, 2)
    return x / np.sqrt((x ** 2).sum())


def balance(x, most=0.4):
    """Small speakers cannot play the lowest notes, and a sound made mostly of them is only mud there.
    So they never get more than this share of its energy."""
    deep = low(x, 150, 2)
    rest = x - deep
    gain = np.sqrt(most / (1 - most) * (rest ** 2).sum() / (deep ** 2).sum())
    return rest + deep * min(gain, 1)


def mix(*parts, wet=0.1, room=1.0, dark=2800, top=11000, wide=False, peak=0.9):
    """parts are (sound, at in seconds, gain). Wide ones get a different echo in each ear."""
    # The filters reach a little back in time. Without room before the blow they would begin it with a click.
    lead = int(0.008 * SR)
    n = lead + max(int(at * SR) + len(x) for x, at, _ in parts) + int(room * SR * (0.9 if wet else 0))
    dry = np.zeros(n)
    for x, at, gain in parts:
        i = lead + int(at * SR)
        dry[i: i + len(x)] += x * gain
    dry = balance(low(dry, top * 1.6))
    ears = [dry + (fftconvolve(dry, hall(room, dark, seed))[:n] * wet if wet else 0) for seed in ((1, 2) if wide else (1,))]
    out = np.stack(ears)
    out[:, :lead] *= np.sin(np.linspace(0, np.pi / 2, lead)) ** 2
    # Stop where it can no longer be heard.
    level = np.abs(out).max(0)
    last = len(level) - np.argmax(level[::-1] > level.max() * 0.002)
    out = out[:, :last]
    end = min(int(0.06 * SR), last)
    out[:, -end:] *= np.linspace(1, 0, end)
    return out * peak / np.abs(out).max()


def of(k, *names):
    return names[k % len(names)]


# ---------------------------------------------------------------- the tide

def water(name, seconds, start, speed):
    """A stream of any length out of a looped recording."""
    x = load(name)
    need = int((start + seconds) * speed * SR) + 4800
    lap = int(0.25 * SR)
    fade = np.sin(np.linspace(0, np.pi / 2, lap))
    out = x.copy()
    while len(out) < need:
        nxt = x.copy()
        nxt[:lap] *= fade
        out[-lap:] *= fade[::-1]
        out = np.concatenate([out[:-lap], out[-lap:] + nxt[:lap], nxt[lap:]])
    out = out[int(start * speed * SR): int((start + seconds) * speed * SR)]
    out = fft_resample(out, int(seconds * SR))
    return out / np.sqrt((out ** 2).mean()) * 0.2


def sweep(x, path):
    """Opens or closes over a sound like a lid: path gives its brightness in Hz, moment by moment."""
    edges = np.geomspace(150, 9000, 13)
    layers = np.stack([low(x, f, 2) for f in edges])
    where = np.interp(np.log(path), np.log(edges), np.arange(len(edges)))
    i = np.clip(where.astype(int), 0, len(edges) - 2)
    part = where - i
    at = np.arange(len(x))
    return layers[i, at] * (1 - part) + layers[i + 1, at] * part


def tide_rise():
    """A wave comes in: it swells from far below, breaks softly, and settles high."""
    n = 3.6
    t = secs(n)
    swell = np.interp(t, [0, 0.35, 1.25, 1.7, 2.5, n], [0, 0.12, 1.0, 0.8, 0.28, 0]) ** 1.3
    bright = np.exp(np.interp(t, [0, 1.25, 2.2, n], np.log([260, 4200, 1900, 700])))
    sea = sweep(water("loop_water_02", n, 0.2, 0.62) + 0.7 * water("water_loop_03", n, 1.0, 0.8), bright) * swell
    return mix((snd("soft_heavy_1", 0.7), 0, 0.22), (sea / np.abs(sea).max(), 0.05, 1.0), (low(snd("splash_11", 0.6), 2600), 1.05, 0.3), (low(snd("splash_05", 0.55), 2200), 1.3, 0.18),
               (drone((73.4, 110, 146.8), 3.0, 1.3, 1.4, 1.12), 0.1, 0.16), wet=0.2, room=2.2, dark=2000, top=7000, wide=True)


def tide_drain():
    """The sea lets go: the water pours away, darker and slower, and leaves the last of it dripping."""
    n = 3.4
    t = secs(n)
    fall = np.interp(t, [0, 0.25, 0.7, 1.8, 2.8, n], [0, 0.75, 1.0, 0.5, 0.14, 0]) ** 1.2
    bright = np.exp(np.interp(t, [0, 0.4, 1.8, n], np.log([1400, 3200, 800, 260])))
    sea = sweep(water("loop_water_02", n, 3.0, 0.8) + 0.6 * water("water_loop_01", n, 0.5, 0.75), bright) * fall
    gulps = low(snd("bubbles_1", 0.6, 1.9, 0.6, 0.5, 0.9), 1400)
    return mix((snd("soft_heavy_2", 0.62), 0, 0.3), (sea / np.abs(sea).max(), 0.05, 1.0), (gulps, 1.2, 0.3), (snd("drops", 0.85, 0.5, 0.0, 0, 0.3), 2.9, 0.09), (snd("drops", 0.7, 0.5, 0.0, 0, 0.3), 3.45, 0.06),
               (drone((82.4, 110, 164.8), 2.8, 0.4, 1.8, 0.84), 0.05, 0.16), wet=0.2, room=2.2, dark=1800, top=6500, wide=True)


# ---------------------------------------------------------------- the lamplighter

def step(k):
    return mix((snd(f"concrete_{k % 5}", 0.92 + 0.03 * k), 0, 0.8), (low(snd(f"rpgstep_{k}", 1.0), 3000), 0.004, 0.55), wet=0.05, room=0.5)


def jump(k):
    return mix((snd(f"cloth_{1 + k}", 1.25, 0.34, fall=0.15), 0, 0.8), (low(snd(f"swish_{5 - k}", 0.8), 3000), 0.01, 0.35), wet=0.05, room=0.5, top=6000)


def land(k):
    return mix((snd(f"carpet_{(0, 1, 3)[k]}", 0.8), 0, 0.9), (snd(f"concrete_{k}", 0.75), 0, 0.6), (low(snd("leather", 1.1), 2500), 0.01, 0.3), wet=0.06, room=0.6)


def land_hard(k):
    return mix((snd(f"punch_{k}", 0.8), 0, 0.9), (low(snd(f"rockfall_{1 + k}", 0.9), 3500), 0.02, 0.35), (thump(80, 42, 0.35, 11), 0, 0.5), wet=0.12, room=1.0)


def dash(k):
    return mix((snd(f"combo_{1 + k}" if k != 1 else "twirl_small_2", (1.3, 1.5, 1.6)[k], 0.5, fall=0.25), 0, 0.9), (snd(f"swosh_{(30, 33, 38)[k]}", 0.9), 0, 0.55), wet=0.1, room=0.8, top=6500)


def slash(k):
    return mix((snd(of(k, "classic_swish_1", "classic_swish_3", "swish_2", "swish_3", "swish_5", "swish_6"), 0.95), 0, 1.0), (snd(f"swosh_{(15, 17, 20, 22, 26, 36)[k]}", 1.0), 0, 0.4),
               (snd("blade_1", 0.8), 0.02, 0.05), wet=0.07, room=0.6, top=8000)


def hit(k):
    return mix((snd(f"punch_{k}", 1.0), 0, 1.0), (snd(of(k, "hit_1", "hit_3", "hit_8", "hit_6", "hit_1"), 0.9), 0, 0.45), (low(snd("slice_2" if k % 2 else "slice_1", 1.1, 0.25, fall=0.15), 4500), 0, 0.14), wet=0.08, room=0.7, top=8000)


def kill(k):
    return mix((snd(f"punch_{k + 1}", 0.75), 0, 1.0), (snd(f"breaking_{1 + k}", 0.75), 0.01, 0.4), (snd(f"fire_{(1, 2, 7)[k]}", 0.8), 0.04, 0.3), (thump(90, 38, 0.5, 8), 0, 0.5), wet=0.16, room=1.4, top=7500)


def clank(k):
    return mix((snd(f"plate_light_{k}", 0.9), 0, 1.0), (low(snd(f"metal_heavy_{k}", 0.9), 4000), 0, 0.6), (low(snd(of(k, "metal_4", "metal_5", "metal_1", "metal_10"), 0.9), 3000), 0, 0.3), wet=0.1, room=1.0, top=7000)


def hurt(k):
    return mix((snd(f"punch_{2 + k}", 0.85), 0, 1.0), (low(snd(f"glass_heavy_{k}", 0.7), 3500), 0, 0.4), (thump(95, 40, 0.5, 8), 0, 0.5), (snd(f"cloth_{2 + k}", 1.0), 0.03, 0.25), wet=0.15, room=1.3, top=6500)


def death():
    return mix((snd("punch_3", 0.6), 0, 1.0), (snd("bell_heavy_1", 0.45), 0, 0.5), (thump(70, 30, 1.2, 3.5), 0, 0.6), (snd("leather", 0.8), 0.72, 0.5), (snd("fire_4", 0.55, fall=0.8), 0.3, 0.25), wet=0.3, room=2.6, dark=1800, top=5500, wide=True)


def wake():
    return mix((snd("fire_3", 0.75, rise=0.15), 0, 0.5), (bells((293.7, 440, 587.3), 0.22, 1.6, (0.7, 0.8, 1)), 0.15, 0.4), wet=0.3, room=2.2, top=6000, wide=True)


def heal():
    return mix((bells((440, 587.3, 880), 0.09, 2.0, (0.7, 0.8, 1)), 0, 0.6), (snd("fire_2", 0.85), 0, 0.45), wet=0.25, room=1.8, top=7000, wide=True)


def heal_charge():
    return mix((drone((293.7, 440), 0.8, 0.6, 0.12, 1.06), 0, 0.35), (low(snd("fire_5", 1.2, 0.8, rise=0.4, fall=0.15), 3000), 0, 0.5), wet=0.08, room=0.7)


def oil_low():
    return mix((snd("tin_0", 0.8), 0, 0.8), (snd("tin_1", 0.68), 0.13, 0.8), wet=0.08, room=0.6, top=5000)


def flare(k):
    return mix((snd(f"fire_{(4, 3)[k]}", 0.8), 0, 1.0), (snd(f"bang_{(1, 7)[k]}", 0.7), 0, 0.45), (thump(100, 40, 0.6, 7), 0, 0.6), wet=0.18, room=1.5, top=7000)


def flare_burst(k):
    return mix((snd(f"bang_{(2, 4, 9)[k]}", 0.75), 0, 1.0), (snd(f"fire_{(6, 1, 2)[k]}", 0.85), 0.03, 0.5), (thump(90, 36, 0.7, 6), 0, 0.6), wet=0.2, room=1.7, top=6500)


def splash(k):
    return mix((low(snd(f"splash_{('11', '02', '05')[k]}", 0.72), 6000), 0, 1.0), (snd("water_in", 0.8), 0, 0.6), (snd(f"soft_heavy_{k}", 0.9), 0, 0.3), wet=0.12, room=1.1, top=7000)


def surface(k):
    return mix((snd("water_out", 0.85), 0, 0.7), (low(snd(f"splash_{('13', '14')[k]}", 0.85), 5000), 0.02, 0.5), (snd("drops", 1.0, 0.4, fall=0.25), 0.4, 0.1), wet=0.12, room=1.1, top=7000)


def swim(k):
    return mix((low(snd("water_loop_03", 0.85, 0.7, 1.3 * k, 0.22, 0.4), 2200), 0, 1.0), (low(snd(f"slime_{('07', '04', '02', '08')[k]}", 0.7), 1500), 0.1, 0.18), wet=0.08, room=0.8, top=4500)


def shove(k):
    return mix((low(snd("rolling", 0.6, 0.55, 0.15 * k, 0.1, 0.25), 2500), 0, 0.9), (low(snd(f"scrape_{1 + k}", 0.6, 0.55, rise=0.06, fall=0.2), 2600), 0, 0.5), (snd(f"wood_squeak_{1 + k % 2}", 0.6), 0.08, 0.1), wet=0.08, room=0.7)


# ---------------------------------------------------------------- the town

def switch(k):
    return mix((snd(f"switch_{1 + k}", 0.75), 0, 0.7), (snd(f"metal_heavy_{1 + k}", 0.8), 0.07, 0.8), (low(snd("latch", 0.8), 5000), 0.05, 0.3), wet=0.12, room=1.0, top=7000)


def winch():
    clicks = [(low(snd("latch", 0.75 + 0.02 * k), 3500), 0.13 * k, 0.45) for k in range(7)]
    return mix(*clicks, (snd("creak_2", 0.7), 0.1, 0.22), (snd("wood_heavy_0", 0.8), 0.95, 1.0), wet=0.12, room=1.1, top=6000)


def gate_open():
    return mix((snd("metal_slam", 0.8), 0, 0.5), (low(water("rolling", 1.8, 0, 0.5), 1800) * np.hanning(int(1.8 * SR)) ** 0.5 * 3, 0.1, 0.5),
               *[(low(snd(f"chain_{1 + k % 3}", 0.5), 3500), 0.2 + 0.24 * k, 0.16) for k in range(7)], (snd("plate_heavy_1", 0.7), 1.9, 1.0), (thump(75, 36, 0.5, 8), 1.9, 0.5), wet=0.2, room=1.8, dark=2200, top=5500)


def gate_slam():
    return mix((low(snd("chain_3", 0.6), 4000), 0, 0.25), (snd("metal_slam", 0.6), 0.12, 0.8), (snd("plate_heavy_4", 0.55), 0.12, 1.0), (snd("mining_0", 0.7), 0.14, 0.6), (thump(75, 30, 0.9, 5), 0.12, 0.7), wet=0.28, room=2.4, dark=2000, top=5500, wide=True)


def door(k):
    return mix((low(snd(f"door_open_{1 + k}", 0.8), 5000), 0, 0.6), (snd(f"door_shut_{(4, 3)[k]}", 0.72), 0.75, 1.0), (thump(80, 45, 0.3, 12), 0.76, 0.35), wet=0.16, room=1.5, dark=2200, top=6000)


def door_locked(k):
    return mix((snd(f"wood_hit_{1 + k}", 0.9), 0, 0.9), (snd(f"wood_hit_{2 - k}", 0.85), 0.15, 0.8), (low(snd("latch", 0.8), 3500), 0.03, 0.25), wet=0.1, room=0.9, top=2600)


def refuse():
    return mix((snd("wood_hit_3", 0.8), 0, 0.7), (snd("wood_heavy_2", 0.8), 0, 0.7), (snd("metal_heavy_3", 0.7), 0.01, 0.7), wet=0.14, room=1.1, top=4000)


def chest():
    return mix((low(snd("lock_open", 0.9), 6000), 0, 0.4), (snd("box_open", 0.8), 0.3, 0.9), (snd("creak_2", 0.85), 0.3, 0.15), (bells((587.3, 880, 1174.7), 0.1, 2.2, (0.6, 0.8, 1)), 0.6, 0.35), wet=0.2, room=1.6, top=7000, wide=True)


def lamp(k):
    return mix((snd(f"fire_{(1, 2)[k]}", 0.8), 0, 1.0), (snd("soft_heavy_0", 0.8), 0, 0.35), (bells((440,), 0.1, 1.8), 0.08, 0.22), wet=0.2, room=1.6, top=6500)


def checkpoint():
    return mix((snd("fire_3", 0.8), 0, 0.45), (snd("ship_bell", 0.5, 2.4, fall=1.2), 0.1, 0.35), (bells((293.7, 440, 587.3, 880), 0.16, 1.5, (0.7, 0.7, 0.8, 1)), 0.25, 0.5), wet=0.3, room=2.6, top=6500, wide=True)


def solved():
    return mix((bells((293.7, 349.2, 440, 587.3), 0.14, 1.4, (0.8, 0.8, 0.9, 1)), 0, 0.7), (snd("bell_heavy_0", 0.5), 0, 0.3), wet=0.3, room=2.4, top=6000, wide=True)


def pickup():
    return mix((snd("gem_1", 0.9), 0, 0.3), (bells((587.3, 880, 1174.7), 0.08, 2.2, (0.7, 0.8, 1)), 0.02, 0.7), wet=0.25, room=1.8, top=7500, wide=True)


def ability():
    return mix((drone((146.8, 220, 293.7), 3.2, 1.0, 1.6), 0, 0.25), (snd("cymbal", 1.0, 2.6, 3.0, 0.8, 1.0) * 0.5, 0, 0.16), (bells((293.7, 440, 587.3, 880, 1174.7), 0.2, 1.2, (0.6, 0.7, 0.8, 0.9, 1)), 0.7, 0.6), (snd("fire_4", 0.7), 0.6, 0.3), wet=0.35, room=3.0, top=6500, wide=True)


def page():
    return mix((snd("book_2", 0.9), 0, 0.9), (snd("flip_2", 0.9), 0.25, 0.4), wet=0.08, room=0.8, top=7500)


def arrive():
    """The name of a place: one far bell over still water."""
    return mix((low(snd("ship_bell", 0.36, 4.0, fall=2.5), 1500), 0, 0.8), (drone((73.4, 110), 3.6, 1.2, 2.0), 0, 0.35), wet=0.5, room=3.2, dark=1400, top=3500, wide=True)


def ui_move():
    return mix((low(snd("wood_light_0", 1.1), 3500), 0, 1.0), wet=0.04, room=0.4)


def ui_pick():
    return mix((low(snd("wood_light_2", 0.85), 3500), 0, 0.9), (bells((440,), 0.1, 5), 0, 0.3), wet=0.12, room=0.9)


def heart():
    return mix((low(snd("soft_medium_0", 0.75), 400), 0, 1.0), (low(snd("soft_medium_1", 0.68), 350), 0.27, 0.75), (low(snd("concrete_2", 0.6), 600), 0, 0.25), (low(snd("concrete_3", 0.55), 500), 0.27, 0.16), wet=0)


# ---------------------------------------------------------------- the creatures

def skitter(k):
    return mix((low(snd(f"bug_{('02', '12', '05', '09')[k]}", 0.85), 5000), 0, 0.8), (low(snd(f"stones_{1 + k}", 1.3, 0.3, fall=0.15), 4500), 0.02, 0.35), wet=0.06, room=0.6, top=5500)


def flutter():
    flaps = [(low(snd(f"cloth_{1 + k % 4}", 1.9, 0.11, 0.05, 0.02, 0.05), 3000), 0.085 * k, 0.9 - 0.06 * k) for k in range(8)]
    return mix(*flaps, wet=0.08, room=0.7, top=4500)


def dive(k):
    return mix((snd(f"twirl_small_{(3, 5)[k]}", 1.3), 0, 0.9), (low(snd(f"screech_{1 + k}", 0.9), 4500), 0, 0.3), wet=0.1, room=0.9, top=6000)


def sentry():
    return mix((snd("monster_08", 0.75), 0, 1.0), (low(snd("metal_fall_2", 0.8), 3500), 0.05, 0.25), wet=0.14, room=1.1, top=5000)


def sentry_charge():
    return mix((snd("monster_15", 0.7), 0, 0.9), *[(snd(f"plate_light_{k}", 0.75), 0.17 * k, 0.45) for k in range(3)], wet=0.12, room=1.0, top=5000)


def sentry_open():
    return mix((snd("breath_1", 0.75), 0.05, 0.7), (low(snd("metal_4", 0.8), 3000), 0, 0.4), wet=0.12, room=1.0, top=5000)


# ---------------------------------------------------------------- the Tollkeeper

def voice(name, speed, seconds=None):
    """A real animal's throat, slowed until it is the size of a house, with itself an octave down."""
    x = snd(name, speed, seconds)
    under = snd(name, speed * 0.62)[: len(x)]
    x[: len(under)] += low(under, 500) * 0.6
    return x / np.abs(x).max()


def boss_wake():
    return mix((low(snd("metal_fall_1", 0.5), 2500), 0, 0.4), (voice("monster_20", 0.62), 0.5, 1.0), (drone((49, 73.4), 2.4, 0.8, 1.2), 0, 0.4), wet=0.3, room=2.6, dark=1700, top=4500, wide=True)


def boss_roar(k):
    return mix((voice(of(k, "roar_06", "roar_05"), 0.55), 0, 1.0), (voice(of(k, "roar_rpg_03", "monster_04"), 0.6), 0.06, 0.6), (snd("bang_1", 0.45), 0, 0.25), (thump(70, 36, 1.0, 4), 0, 0.5), wet=0.32, room=2.8, dark=1900, top=5000, wide=True)


def boss_heave(k):
    return mix((voice(of(k, "grunt_01", "grunt_04", "grunt_05", "monster_12"), 0.66), 0, 1.0), (snd(f"twirl_small_{1 + k}", 1.1, 0.8, 0.1, fall=0.3), 0.08, 0.45), wet=0.16, room=1.5, top=5000)


def boss_step(k):
    return mix((snd(f"plate_heavy_{k}", 0.62), 0, 0.8), (snd(f"wood_heavy_{k}", 0.6), 0, 0.8), (low(snd(f"rockfall_{2 + k % 2}", 0.9), 3000), 0.03, 0.22), wet=0.14, room=1.3, top=4500)


def boss_slam(k):
    return mix((snd(f"mining_{(1, 3, 4)[k]}", 0.65), 0, 1.0), (snd(f"bang_{(1, 6, 8)[k]}", 0.55), 0, 0.7), (snd(f"rockfall_{1 + k}", 0.75), 0.06, 0.45), (snd(f"plate_heavy_{k}", 0.5), 0, 0.5), (thump(80, 30, 1.0, 4.5), 0, 0.7), wet=0.26, room=2.3, dark=2000, top=5500, wide=True)


def boss_wave(k):
    return mix((low(snd(f"twirl_{(1, 3)[k]}", 0.85), 2500), 0, 0.9), (low(water("rolling", 1.0, 0.1 * k, 0.5), 1200) * np.hanning(SR) * 4, 0, 0.5), wet=0.14, room=1.3, top=4000)


def boss_throw():
    return mix((voice("grunt_05", 0.62), 0, 0.6), (snd("twirl_2", 0.9), 0.02, 1.0), *[(low(snd(f"chain_{1 + k % 3}", 0.5), 3500), 0.1 + 0.16 * k, 0.16) for k in range(5)], wet=0.16, room=1.5, top=5500)


def boss_anchor():
    return mix((snd("bell_heavy_1", 0.5), 0, 0.6), (snd("plate_heavy_4", 0.55), 0, 1.0), (snd("mining_2", 0.7), 0, 0.7), (snd("rock_break_1", 0.8), 0.02, 0.3), (thump(80, 34, 0.7, 6), 0, 0.5), wet=0.22, room=2.0, top=5500)


def boss_whirl():
    return mix(*[(snd(f"twirl_small_{1 + k}", 1.25, 0.6, 0.12, 0.08, 0.3), 0.2 * k, 1.0) for k in range(4)], (voice("grunt_01", 0.6), 0, 0.5), wet=0.14, room=1.3, top=5000)


def boss_coals():
    return mix((snd("fire_4", 0.6), 0, 1.0), (voice("breath_2", 0.55), 0, 0.5), (thump(90, 40, 0.5, 8), 0, 0.4), wet=0.18, room=1.6, top=5500)


def boss_bell(k):
    return mix((snd("bell_heavy_0" if k % 2 else "bell_heavy_1", 0.42 + 0.04 * k), 0, 1.0), (snd("ship_bell", 0.3 + 0.03 * k, 3.5, fall=2.0), 0, 0.5), (thump(70, 42, 1.0, 4), 0, 0.4), wet=0.4, room=3.0, dark=1800, top=4500, wide=True)


def bell_fall(k):
    return mix((snd(f"bell_heavy_{(0, 3)[k]}", 0.8), 0, 0.9), (snd("plate_heavy_2", 0.75), 0, 0.7), (snd(f"rockfall_{1 + k}", 0.9), 0.02, 0.35), wet=0.18, room=1.6, top=6000)


def boss_hurt(k):
    return mix((voice(of(k, "hurt_rpg_01", "die_03", "monster_03"), 0.58), 0, 1.0), wet=0.2, room=1.7, top=5000)


def boss_hit(k):
    return mix((snd(f"punch_{k}", 0.85), 0, 1.0), (low(snd(f"glass_heavy_{k}", 0.75), 4500), 0, 0.45), (snd(f"fire_{(7, 1, 7, 2)[k]}", 1.0, 0.5, fall=0.3), 0.01, 0.35), (thump(95, 42, 0.4, 9), 0, 0.5), wet=0.14, room=1.2, top=7000)


def boss_open():
    return mix((low(snd("metal_open", 0.75), 4000), 0, 0.45), (voice("breath_1", 0.55), 0.25, 0.9), wet=0.16, room=1.5, top=4500)


def boss_breath(k):
    return mix((low(voice(of(k, "breath_1", "breath_2", "snore_2"), 0.5), 2200), 0, 1.0), wet=0.14, room=1.4, top=3500)


def boss_stagger():
    return mix((voice("die_03", 0.5), 0, 0.9), (snd("plate_heavy_4", 0.5), 0.35, 0.9), (snd("mining_3", 0.65), 0.35, 0.7), (low(snd("metal_fall_1", 0.6), 3000), 0.45, 0.25), (thump(75, 32, 0.9, 5), 0.35, 0.6), wet=0.26, room=2.2, dark=2000, top=5000, wide=True)


def boss_leap():
    return mix((voice("monster_12", 0.6), 0, 0.6), (snd("twirl_3", 0.85), 0.02, 1.0), (snd("cloth_3", 0.7), 0, 0.3), wet=0.14, room=1.4, top=4500)


def boss_haul():
    return mix(*[(low(snd(f"chain_{1 + k % 3}", 0.45), 3200), 0.17 * k, 0.28) for k in range(9)], (low(snd("scrape_2", 0.45, 1.5, rise=0.1, fall=0.4), 2200), 0.1, 0.5), (voice("grunt_04", 0.6), 0, 0.8), wet=0.16, room=1.5, top=4500)


def boss_fall():
    return mix((voice("roar_rpg_02", 0.38), 0, 1.0), (low(snd("metal_fall_1", 0.55), 3000), 1.0, 0.35), (snd("plate_heavy_4", 0.5), 1.5, 0.5), (snd("bang_6", 0.42), 2.5, 0.8), (snd("mining_4", 0.5), 2.5, 1.0), (snd("rock_break_1", 0.6), 2.55, 0.35), (thump(70, 27, 1.6, 3), 2.5, 0.8),
               (snd("bell_heavy_1", 0.35), 2.5, 0.4), wet=0.34, room=3.2, dark=1700, top=5000, wide=True)


def you_died():
    return mix((snd("ship_bell", 0.27, 5.0, fall=3.0), 0, 0.5), (snd("bell_heavy_1", 0.34), 0, 0.7), (drone((36.7, 55, 73.4), 5.0, 0.05, 4.0, 0.97), 0, 0.7), (drone((146.8, 174.6), 4.5, 1.8, 2.4), 0.3, 0.14), wet=0.5, room=4.0, dark=1300, top=3200, wide=True)


def elite_felled():
    return mix((snd("bell_heavy_0", 0.42), 0, 0.7), (drone((73.4, 146.8, 220, 293.7), 4.5, 0.6, 3.0), 0, 0.5), (bells((293.7, 440, 587.3), 0.02, 0.9), 0.1, 0.4), (thump(75, 36, 1.2, 3.5), 0, 0.6), wet=0.45, room=3.6, dark=2000, top=5000, wide=True)


TAKES = {"step": 6, "jump": 3, "land": 3, "land_hard": 2, "dash": 3, "slash": 6, "hit": 5, "kill": 3, "clank": 4, "hurt": 3, "flare": 2, "flare_burst": 3, "splash": 3, "surface": 2, "swim": 4, "shove": 3, "switch": 2,
         "door": 2, "door_locked": 2, "lamp": 2, "skitter": 4, "dive": 2, "boss_roar": 2, "boss_heave": 4, "boss_step": 4, "boss_slam": 3, "boss_wave": 2, "boss_bell": 3, "bell_fall": 2, "boss_hurt": 3, "boss_hit": 4, "boss_breath": 3}
ONCE = ["tide_rise", "tide_drain", "death", "wake", "heal", "heal_charge", "oil_low", "winch", "gate_open", "gate_slam", "refuse", "chest", "checkpoint", "solved", "pickup", "ability", "page", "arrive", "ui_move", "ui_pick", "heart",
        "flutter", "sentry", "sentry_charge", "sentry_open", "boss_wake", "boss_throw", "boss_anchor", "boss_whirl", "boss_coals", "boss_open", "boss_stagger", "boss_leap", "boss_haul", "boss_fall", "you_died", "elite_felled"]
ALL = {**{name: (name, ()) for name in ONCE}, **{f"{name}_{k + 1}": (name, (k,)) for name, count in TAKES.items() for k in range(count)}}


def render(name):
    make, args = ALL[name]
    data = globals()[make](*args).T
    path = OUT / f"{name}.ogg"
    path.parent.mkdir(parents=True, exist_ok=True)
    with sf.SoundFile(path, "w", SR, data.shape[1], format="OGG", subtype="VORBIS", compression_level=0.2) as f:
        for i in range(0, len(data), 8192):
            f.write(data[i: i + 8192])
    return f"{name}: {len(data) / SR:.2f} s, {data.shape[1]} ch, {path.stat().st_size // 1024} KB"


if __name__ == "__main__":
    fetch()
    names = [n for n in ALL if not sys.argv[1:] or any(n.startswith(a) for a in sys.argv[1:])]
    with ProcessPoolExecutor(6) as pool:
        for line in pool.map(render, names):
            print(line, flush=True)
