"""Composes and synthesises the title's music and air. Nothing here is sampled or downloaded: it is
all team-original. Everything else comes from mix_audio.py and mix_sfx.py.

Run from the project root, in a virtual environment with numpy, scipy and soundfile:
    python tools/make_audio.py            # everything
    python tools/make_audio.py harbour    # only this

Loops are written into a circular buffer: a note or an echo that runs past the end carries on at the
start, so there is no seam to hide. All the music shares one theme, LAMP.
"""
import math, pathlib, sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
import soundfile as sf
from scipy.signal import fftconvolve, butter, sosfilt

OUT = pathlib.Path("assets/audio")
SR = 44100
TAU = math.tau


def hz(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


def secs(d):
    return np.arange(int(d * SR)) / SR


def filt(x, kind, freq, order=2):
    return sosfilt(butter(order, freq, kind, fs=SR, output="sos"), x)


def env(t, attack, hold, release, curve=1.0):
    """Up, along and down again, without a corner at either end."""
    up = np.clip(t / max(attack, 1e-4), 0, 1)
    down = np.clip((attack + hold + release - t) / max(release, 1e-4), 0, 1)
    return (np.sin(up * np.pi / 2) ** 2) * (np.sin(down * np.pi / 2) ** 2) ** curve


class Mix:
    """A stereo buffer with a dry part and a part that goes to the reverb."""

    def __init__(self, seconds, loop, room=2.6, dark=3200.0, seed=1):
        self.n, self.loop, self.room, self.dark = int(seconds * SR), loop, room, dark
        self.dry, self.wet = np.zeros((2, self.n)), np.zeros((2, self.n))
        self.rng = np.random.default_rng(seed)

    def add(self, sig, at=0.0, gain=1.0, pan=0.0, send=0.3):
        angle = (pan + 1) * np.pi / 4
        left, right = math.cos(angle) * gain, math.sin(angle) * gain
        i = int(at * SR)
        index = np.arange(i, i + len(sig))
        if self.loop:
            index %= self.n
        else:
            keep = index < self.n
            index, sig = index[keep], sig[keep]
        for ch, g in ((0, left), (1, right)):
            np.add.at(self.dry[ch], index, sig * g)
            if send:
                np.add.at(self.wet[ch], index, sig * g * send)

    def finish(self, rms=None, peak=0.89):
        t = secs(min(self.room * 1.5, self.n / SR - 0.05))
        out = self.dry.copy()
        for ch in (0, 1):
            tail = self.rng.standard_normal(len(t))
            # The far wall eats the brightness first.
            bright = filt(tail, "low", self.dark * 2.0) * np.exp(-t * 11.0 / self.room)
            body = filt(tail, "low", self.dark * 0.45) * np.exp(-t * 6.0 / self.room) * 1.6
            ir = (bright + body) * np.clip((t - 0.012) / 0.02, 0, 1)
            ir = filt(ir, "high", 130.0)
            ir /= np.sqrt((ir ** 2).sum())
            send = self.wet[ch] * 0.8 + self.wet[1 - ch] * 0.2
            if self.loop:
                out[ch] += np.fft.irfft(np.fft.rfft(send) * np.fft.rfft(ir, self.n), self.n)
            else:
                out[ch] += fftconvolve(send, ir)[: self.n]
        if rms:
            out *= 10 ** (rms / 20) / np.sqrt((out ** 2).mean())
            out = np.where(np.abs(out) > 0.6, np.sign(out) * (0.6 + 0.3 * np.tanh((np.abs(out) - 0.6) / 0.3)), out)
        top = np.abs(out).max()
        if not rms or top > peak:
            out *= peak / top
        if not self.loop:
            n = min(int(0.02 * SR), self.n)
            out[:, -n:] *= np.linspace(1, 0, n)
        return out


# ---------------------------------------------------------------- instruments

def piano(m, dur=3.0, vel=0.7):
    """A felted upright: few partials, slightly stretched, two strings a hair apart."""
    f = hz(m)
    t = secs(min(dur + 1.2, 6.0))
    out = np.zeros_like(t)
    life = 2.6 * (261 / f) ** 0.45
    for n in range(1, 11):
        fn = f * n * math.sqrt(1 + 3.5e-4 * n * n)
        if fn > 7000:
            break
        a = n ** -1.25 * math.exp(-n * (0.52 - 0.3 * vel)) * (1 + 0.3 * math.sin(n * 2.1))
        decay = np.exp(-t * (1 + 0.45 * n) / life)
        out += a * decay * (np.sin(TAU * fn * 0.9997 * t) + 0.8 * np.sin(TAU * fn * 1.0004 * t + n))
    thump = filt(np.random.default_rng(m).standard_normal(len(t)), "low", 420) * np.exp(-t * 55) * 0.35
    return (out * vel + thump * vel * 0.5) * np.clip(t / 0.005, 0, 1) * env(t, 0.001, dur, 1.0)


def strings(m, dur, bright=900.0, attack=0.9, release=1.3, voices=5):
    f = hz(m)
    t = secs(attack * 0.3 + dur + release)
    rng = np.random.default_rng(m * 7 + int(dur * 10))
    out = np.zeros_like(t)
    for v in range(voices):
        cents = (v - (voices - 1) / 2) * 5.5
        wobble = 0.0022 * np.sin(TAU * (4.6 + 0.35 * v) * t + rng.uniform(0, TAU)) * np.clip(t / 1.2, 0, 1)
        phase = TAU * np.cumsum(f * 2 ** (cents / 1200) * (1 + wobble)) / SR + rng.uniform(0, TAU)
        for n in range(1, int(min(24, 5200 / f)) + 1):
            out += np.sin(n * phase + rng.uniform(0, TAU)) / n / (1 + (n * f / bright) ** 2)
    return out / voices * env(t, attack, max(dur - attack * 0.7, 0.05), release)


def cello(m, dur, vel=0.8, attack=0.16):
    f = hz(m)
    t = secs(dur + 0.45)
    vib = 0.0045 * np.sin(TAU * 5.1 * t) * np.clip((t - 0.25) / 0.5, 0, 1)
    phase = TAU * np.cumsum(f * (1 + vib)) / SR
    out = np.zeros_like(t)
    for n in range(1, int(min(26, 4800 / f)) + 1):
        fn = n * f
        body = 1 / (1 + (fn / 1100) ** 2) + 0.5 * math.exp(-((fn - 450) / 170) ** 2) + 0.35 * math.exp(-((fn - 1250) / 260) ** 2)
        out += np.sin(n * phase + n * n * 0.7) * body / n ** 0.9
    bow = filt(np.random.default_rng(m).standard_normal(len(t)), "band", [900, 2800]) * 0.02
    return (out + bow) * vel * env(t, attack, max(dur - attack, 0.05), 0.4)


def choir(m, dur, attack=1.3, release=1.8):
    """Voices on 'oo' opening towards 'ah'."""
    f = hz(m)
    t = secs(dur + release)
    rng = np.random.default_rng(m * 3)
    out = np.zeros_like(t)
    for v in range(4):
        wob = 0.005 * np.sin(TAU * (4.9 + 0.3 * v) * t + rng.uniform(0, TAU)) + 0.0015 * np.sin(TAU * 0.7 * t + v)
        phase = TAU * np.cumsum(f * 2 ** ((v - 1.5) * 7 / 1200) * (1 + wob)) / SR + rng.uniform(0, TAU)
        for n in range(1, int(min(18, 3600 / f)) + 1):
            fn = n * f
            a = math.exp(-((fn - 420) / 220) ** 2) + 0.45 * math.exp(-((fn - 820) / 230) ** 2) + 0.14 * math.exp(-((fn - 2500) / 400) ** 2) + 0.05
            out += np.sin(n * phase + rng.uniform(0, TAU)) * a
    return out / 4 * env(t, attack, max(dur - attack, 0.05), release)


def bell(m, dur=5.0, vel=0.8, strike=1.0):
    f = hz(m)
    t = secs(dur)
    out = np.zeros_like(t)
    for ratio, a, life in ((0.5, 0.6, 1.0), (1, 1, 0.8), (1.19, 0.7, 0.62), (1.5, 0.35, 0.5), (2, 0.7, 0.42), (2.52, 0.3, 0.3),
                           (2.66, 0.25, 0.28), (3.01, 0.3, 0.2), (4.17, 0.22, 0.13), (5.43, 0.15, 0.09), (6.8, 0.1, 0.06)):
        if f * ratio < 12000:
            beat = 1 + 0.12 * np.sin(TAU * (0.6 + ratio * 0.3) * t)
            out += a * (strike if ratio > 2 else 1) * np.exp(-t * 4.6 / (dur * life)) * np.sin(TAU * f * ratio * t) * beat
    return out * vel * np.clip(t / 0.002, 0, 1) * np.clip((dur - t) / 0.1, 0, 1)


def drop(f=900, seed=0, size=1.0):
    """One drip: a bubble closing, its note rising as it does."""
    t = secs(0.16 * size)
    return np.sin(TAU * np.cumsum(f * (1 + 0.9 * (t / t[-1]) ** 2)) / SR) * np.exp(-t * 34 / size) * np.clip(t / 0.002, 0, 1)


# ---------------------------------------------------------------- music

# The theme, as (MIDI note, beats). 0 is a rest. D minor.
LAMP = [(69, 2), (74, 1), (76, 1), (77, 2.5), (76, .5), (74, 1), (72, 2), (69, 2), (67, 1), (72, 1), (76, 2),
        (77, 1.5), (76, .5), (74, 1), (69, 1), (70, 2), (74, 2), (67, 1), (70, 1), (74, 1), (72, 1), (73, 3), (69, 1)]
LAMP_B = [(69, 1), (74, 1), (77, 2), (81, 2.5), (79, .5), (77, 1), (74, 1), (77, 1), (82, 2), (81, 1), (79, 1), (77, 1), (74, 1),
          (77, 2), (76, 1), (74, 1), (74, 1.5), (72, .5), (70, 2), (70, 1), (69, 1), (67, 1), (64, 1), (69, 4)]
CHORDS = {"Dm": (50, 57, 62, 65), "Bb": (46, 58, 62, 65), "F": (53, 57, 60, 65), "C": (48, 55, 60, 64), "Gm": (43, 58, 62, 67), "A": (45, 57, 61, 64),
          "F/C": (48, 57, 60, 65), "Dm/A": (45, 57, 62, 65), "Gm6": (43, 58, 62, 64), "Am": (45, 57, 60, 64), "Em7": (40, 55, 59, 62), "G": (43, 55, 59, 62), "Eb": (51, 55, 58, 63)}


def tune(mix, notes, beat, at, play, gain, pan=0.0, send=0.4, shift=0, sway=0.012):
    for i, (m, beats) in enumerate(notes):
        if m:
            mix.add(play(m + shift, beats * beat), at + sway * math.sin(i * 2.3) + sway, gain * (0.9 + 0.1 * math.sin(i * 1.7)), pan, send)
        at += beats * beat


def song_title():
    beat = 60 / 64
    mix = Mix(beat * 64, True, 3.6, 3000)
    for bar, name in enumerate(["Dm", "Bb", "F", "C", "Dm", "Bb", "Gm", "A", "Dm", "F/C", "Bb", "Gm", "Dm/A", "Bb", "Gm6", "A"]):
        at, c = bar * 4 * beat, CHORDS[name]
        mix.add(strings(c[0] - 12 if c[0] > 47 else c[0], 4 * beat, 420), at, 0.20, 0, 0.35)
        for k, m in enumerate(c[1:]):
            mix.add(strings(m, 4 * beat, 700), at, 0.085 + 0.03 * (bar >= 8), (k - 1) * 0.5, 0.5)
        for k, step in enumerate((0, 1, 2, 3, 2, 1, 3, 2)):
            mix.add(piano(c[step] if step else c[0], beat * 1.4, 0.34), at + k * beat / 2 + 0.01 * (k % 3), 0.32, -0.25 + 0.06 * step, 0.4)
        if bar >= 8:
            mix.add(choir(c[2] + 12, 4 * beat), at, 0.035, 0.3, 0.7)
    tune(mix, LAMP, beat, 0, lambda m, d: piano(m, d, 0.72), 0.52, 0.12)
    tune(mix, LAMP_B, beat, 32 * beat, lambda m, d: piano(m, d, 0.8), 0.5, 0.12)
    tune(mix, LAMP_B, beat, 32 * beat, lambda m, d: cello(m, d), 0.05, -0.3, 0.6, -12)
    return mix.finish(-21)


BOSS_BEAT = 60 / 152


# ---------------------------------------------------------------- ambience

def shaped(n, rng, curve):
    """Noise whose spectrum follows curve(freqs). Made whole in the frequency domain, so it loops."""
    freqs = np.fft.rfftfreq(n, 1 / SR)
    x = np.fft.irfft(np.fft.rfft(rng.standard_normal(n)) * curve(np.maximum(freqs, 1.0)), n)
    return x / np.sqrt((x ** 2).mean())


def band(centre, octaves):
    return lambda f: np.exp(-(np.log2(f / centre) / octaves) ** 2) / np.sqrt(f)


def slow(n, rng, cycles, power=1.0):
    """A wandering level that comes back to where it began, and never falls quite silent."""
    t = np.arange(n) / n
    x = sum(rng.uniform(0.5, 1) * np.sin(TAU * (c * t + rng.uniform())) for c in cycles)
    return 0.25 + 0.75 * ((x - x.min()) / np.ptp(x)) ** power


def add_bed(mix, centre, octaves, gain, cycles=None, power=1.0, width=0.5):
    both = shaped(mix.n, mix.rng, band(centre, octaves))
    level = slow(mix.n, mix.rng, cycles, power) if cycles else 1.0
    for ch in (0, 1):
        own = shaped(mix.n, mix.rng, band(centre, octaves))
        mix.dry[ch] += (both * (1 - width) + own * width) * level * gain


def add_drips(mix, count, gain=0.3, low=700, high=1900):
    for k in range(count):
        mix.add(drop(mix.rng.uniform(low, high), k, mix.rng.uniform(0.7, 1.3)), mix.rng.uniform(0, mix.n / SR), gain * mix.rng.uniform(0.25, 1), mix.rng.uniform(-0.9, 0.9), 2.4)


def creak(seed, f=210, dur=0.9):
    """Rope or timber taking a load: a stick-slip rattle that climbs."""
    rng = np.random.default_rng(seed)
    t = secs(dur)
    rate = f * (0.35 + 0.25 * t / dur + 0.05 * np.sin(TAU * 3 * t + seed))
    saw = (np.cumsum(rate) / SR % 1.0) ** 6
    x = filt(saw + 0.1 * rng.standard_normal(len(t)), "band", [f * 1.6, f * 7])
    return x * env(t, 0.15, dur - 0.5, 0.35) * (0.6 + 0.4 * np.sin(TAU * 5 * t))


def amb_harbour():
    mix = Mix(30, True, 3.0, 2600, 21)
    add_bed(mix, 180, 1.5, 0.5, (3, 4, 7), 1.6)            # the swell
    add_bed(mix, 1300, 1.3, 0.16, (3, 4, 7), 2.6)          # and its foam
    add_bed(mix, 520, 0.35, 0.10, (2, 5, 9), 2.0, 0.8)     # wind in the stone
    add_drips(mix, 7, 0.28)
    for k, at in enumerate((6.5, 19.0, 26.0)):
        mix.add(creak(k, 170 + 30 * k), at, 0.10, (-0.6, 0.5, 0.1)[k], 0.9)
    mix.add(bell(57, 4, 0.5, 0.4), 12.4, 0.05, 0.7, 1.6)   # a buoy, far off
    mix.add(bell(57, 4, 0.5, 0.4), 14.1, 0.03, 0.7, 1.6)
    return mix.finish(-31)


ALL = {"title": ("music", song_title), "harbour": ("ambience", amb_harbour)}


def render(name):
    kind, make = ALL[name]
    out = make()
    path = OUT / kind / f"{name}.ogg"
    path.parent.mkdir(parents=True, exist_ok=True)
    data = out.T
    with sf.SoundFile(path, "w", SR, 2, format="OGG", subtype="VORBIS", compression_level=0.5) as f:
        for i in range(0, len(data), 8192):
            f.write(data[i:i + 8192])
    return f"{kind}/{name}: {len(data) / SR:.1f} s, peak {20 * math.log10(np.abs(data).max()):.1f} dB, rms {10 * math.log10((data ** 2).mean()):.1f} dB, {path.stat().st_size // 1024} KB"


if __name__ == "__main__":
    with ProcessPoolExecutor(6) as pool:
        for line in pool.map(render, sys.argv[1:] or ALL):
            print(line, flush=True)
