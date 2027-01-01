"""Builds the air of each room, and cuts the music into loops, out of real recordings.

Run from the project root, in a virtual environment with numpy, scipy and soundfile (needs curl):
    python tools/mix_audio.py             # fetches the recordings once, then mixes everything
    python tools/mix_audio.py dock_air    # only the files whose names start like this

Where each recording comes from is in tools/audio_sources.json (and sfx_sources.json for the clean
water, drips, chains and creaks); who to credit is in docs/CREDITS.md. Effects: tools/mix_sfx.py.
"""
import json, math, pathlib, subprocess, sys, urllib.parse
from concurrent.futures import ProcessPoolExecutor
from functools import lru_cache
import numpy as np
import soundfile as sf
from scipy.signal import butter, fftconvolve, istft, resample_poly, sosfiltfilt, stft
import make_audio as synth
import mix_sfx

SR = synth.SR
OUT = synth.OUT
RAW = pathlib.Path(".ohmygame/local/sources")
SOURCES = json.loads(pathlib.Path("tools/audio_sources.json").read_text(encoding="utf-8"))


def fetch():
    """Archive.org items and Wikimedia files, kept out of Git. One request at a time per connection."""
    wanted = []
    for name, url in SOURCES.items():
        path = raw_path(name)
        if not path.exists():
            path.parent.mkdir(parents=True, exist_ok=True)
            wanted.append(f'url = "{urllib.parse.quote(url, safe=":/")}"\noutput = "{path.as_posix()}"\n')
    if wanted:
        config = RAW / "fetch.cfg"
        config.write_text("".join(wanted), encoding="utf-8")
        subprocess.run(["curl", "-fsSL", "--parallel", "--parallel-max", "5", "--retry", "3", "-K", str(config)], check=True)


def raw_path(name):
    if name in mix_sfx.SOURCES:
        return mix_sfx.raw_path(name)
    suffix = pathlib.PurePosixPath(SOURCES[name]).suffix
    return RAW / ("music" if name.startswith("m_") else "sfx") / f"{name}{suffix}"


# ---------------------------------------------------------------- recordings

def filt(x, kind, freq, order=2):
    return sosfiltfilt(butter(order, freq, kind, fs=SR, output="sos"), x)


@lru_cache(maxsize=40)
def load(name):
    x, rate = sf.read(raw_path(name), always_2d=True)
    x = x.mean(1)
    if rate != SR:
        g = math.gcd(rate, SR)
        x = resample_poly(x, SR // g, rate // g)
    x = filt(x, "high", 35)
    return x / np.abs(x).max()


@lru_cache(maxsize=60)
def clean(name):
    """The same recording without its film hiss: whatever each band never falls below is taken out of it."""
    x = load(name)
    _, _, bins = stft(x, SR, nperseg=1024)
    size = np.abs(bins)
    noise = np.percentile(size, 12, axis=1, keepdims=True)
    keep = np.clip(1 - 2.0 * noise / (size + 1e-12), 0.12, 1)
    keep = (np.roll(keep, 1, 1) + 2 * keep + np.roll(keep, -1, 1)) / 4
    _, y = istft(bins * keep, SR, nperseg=1024)
    return np.pad(y, (0, max(len(x) - len(y), 0)))[: len(x)]


@lru_cache(maxsize=80)
def events(name, floor=0.35, gap=0.14):
    """Where the separate sounds in a recording begin: a list of sample positions."""
    x = np.abs(load(name))
    hop = SR // 200
    level = x[: len(x) // hop * hop].reshape(-1, hop).max(1)
    loud = level > floor * level.max()
    starts, quiet = [], 10 ** 6
    for i, on in enumerate(loud):
        if on and quiet * hop / SR >= gap:
            # Back to where it really starts to rise.
            j = i
            while j > 0 and i - j < 10 and level[j - 1] > 0.12 * level[i]:
                j -= 1
            starts.append(j * hop)
        quiet = 0 if on else quiet + 1
    return starts


def resample(x, speed):
    """Faster is higher, like tape."""
    if speed == 1.0:
        return x
    n = max(int(len(x) / speed), 8)
    return np.interp(np.arange(n) * speed, np.arange(len(x)), x)


def cut(name, start, seconds, speed=1.0, rise=0.004, fall=None, source=load):
    """A stretch of a recording, by its time in seconds."""
    i = max(int(start * SR), 0)
    x = resample(source(name)[i: i + int(seconds * speed * SR)].copy(), speed)
    fall = min(seconds * 0.5, 0.6) if fall is None else fall
    t = np.arange(len(x)) / SR
    x *= np.clip(t / rise, 0, 1) * np.sin(np.clip((t[-1] - t) / fall, 0, 1) * np.pi / 2) ** 2
    return x / (np.abs(x).max() + 1e-9)


def toll(name, k, seconds, speed):
    """One stroke of a bell that was rung again and again: it fades before the next one falls."""
    starts = events(name)
    k %= len(starts) - 1
    seconds = min(seconds, (starts[k + 1] - starts[k]) / SR / speed - 0.06)
    return cut(name, starts[k] / SR - 0.003, seconds, speed, 0.002, seconds * 0.6, clean)


def low(x, f):
    return filt(x, "low", f)


def high(x, f):
    return filt(x, "high", f)


@lru_cache(maxsize=20)
def hall(seconds, dark):
    t = synth.secs(seconds)
    x = np.random.default_rng(int(seconds * 100)).standard_normal(len(t))
    x = (low(x, dark) * np.exp(-t * 6.5 / seconds) + 0.5 * low(x, dark * 2.5) * np.exp(-t * 13 / seconds)) * np.clip((t - 0.018) / 0.02, 0, 1)
    x = high(x, 160)
    return x / np.sqrt((x ** 2).sum())


# ---------------------------------------------------------------- the air of each place

def bed(name, n, rng, cutoff=None, speed=1.0, start=0.0):
    """A recording laid end over end until it fills the loop, each join hidden under the next."""
    x = resample(load(name)[int(start * SR):], speed)
    if cutoff:
        x = low(x, cutoff)
    x = x / np.sqrt((x ** 2).mean())
    lap = min(int(3 * SR), len(x) // 3)
    fade = np.sin(np.linspace(0, np.pi / 2, lap))
    x[:lap] *= fade
    x[-lap:] *= fade[::-1]
    stride = len(x) - lap
    count = max(round(n / stride), 1)
    if count == 1 and len(x) > n + lap:
        # One pass is long enough: trim it so it laps only over itself.
        x = x[: n + lap].copy()
        x[-lap:] *= fade[::-1]
        stride = n
    out = np.zeros(n)
    for k in range(math.ceil(n / stride)):
        i = int(k * n / math.ceil(n / stride))
        np.add.at(out, np.arange(i, i + len(x)) % n, x)
    return out / np.sqrt((out ** 2).mean())


def clean_cut(name, speed, start=0.0, seconds=None):
    """One of the modern recordings mix_sfx.py uses, on this file's clock."""
    x = mix_sfx.snd(name, speed, seconds, start, 0.0, 0.1)
    return resample_poly(x, 147, 160)


def drops(*speeds):
    return [clean_cut("drops", speed, 0.0, 0.6) for speed in speeds]


def place(seconds, seed, beds, far, rms, room=3.2, dark=1700):
    """beds are (sound, gain). far are (sound, how many, gain, how much hall): single sounds strewn about."""
    n = int(seconds * SR)
    rng = np.random.default_rng(seed)
    dry, wet = np.zeros((2, n)), np.zeros((2, n))
    for k, (x, gain) in enumerate(beds):
        # A second of the same water further along makes the other ear.
        dry[0] += x * gain
        dry[1] += np.roll(x, int((7.3 + k) * SR)) * gain
    for sounds, count, gain, send in far:
        for k in range(count):
            x = sounds[k % len(sounds)]
            i = int((k + rng.uniform(0.15, 0.85)) / count * n)
            index = np.arange(i, i + len(x)) % n
            pan = rng.uniform(-0.8, 0.8)
            for ch, side in ((0, 1 - pan), (1, 1 + pan)):
                np.add.at(dry[ch], index, x * gain * side * (1 - send) * 3)
                np.add.at(wet[ch], index, x * gain * side * send * 3)
    for ch in (0, 1):
        dry[ch] += np.fft.irfft(np.fft.rfft(wet[ch]) * np.fft.rfft(np.roll(hall(room, dark), ch * 90), n), n)
    dry *= 10 ** (rms / 20) / np.sqrt((dry ** 2).mean())
    return np.tanh(dry * 1.1) / 1.1


def amb_cellar_air():
    n = 70 * SR
    drips = drops(0.8, 0.7, 1.0, 0.6)
    groans = [low(cut("shipcreak", s, 3.5, 0.6, 0.8, 1.5), 900) for s in (4, 22, 50)]
    return place(70, 1, [(bed("loop_water_02", n, None, 320, 0.5), 1.0), (bed("tonalwind", n, None, 700, 0.6), 0.5)], [(drips, 26, 0.5, 0.75), (groans, 3, 0.9, 0.7)], -33)


def amb_dock_air():
    n = 90 * SR
    creaks = [cut("boatcreak1", 2, 2.5, 0.8, 0.2, 0.9), cut("boatcreak2", 1.2, 3, 0.75, 0.2, 1.2), clean_cut("creak_1", 0.45)]
    horns = [low(cut("fog", 0.1, 6.5, 0.72, 0.5, 2.5), 700)]
    bells = [low(toll("buoy", k, 3.0, 0.9), 2500) for k in (3, 7, 12)]
    return place(90, 2, [(bed("loop_water_02", n, None, 1500, 0.6), 0.8), (bed("water_loop_03", n, None, 2600, 0.75), 0.6), (bed("windship", n, None, 600), 0.45)], [(creaks, 9, 0.7, 0.4), (horns, 2, 1.1, 0.8), (bells, 7, 0.35, 0.7)], -30)


def amb_street_air():
    n = 80 * SR
    drips = drops(0.9, 0.7, 0.8, 0.6)
    tolls = [low(toll("tolls", 4, 4.5, 0.55), 900)]
    groans = [low(cut("girders", s, 4, 0.45, 1.0, 1.8), 800) for s in (6, 30, 41)]
    return place(80, 3, [(bed("water_loop_01", n, None, 1800, 0.7), 0.7), (bed("underw", n, None, 900, 0.7), 0.8), (bed("oscwind", n, None, 800, 0.6), 0.35)], [(drips, 24, 0.5, 0.7), (tolls, 2, 0.9, 0.85), (groans, 4, 0.8, 0.8)], -30)


def amb_bazaar_air():
    n = 80 * SR
    creaks = [clean_cut(f"creak_{k}", 0.5) for k in (1, 2, 3)] + [cut("boatcreak2", 4.4, 2, 0.7, 0.2, 0.8)]
    chains = [low(clean_cut(f"chain_{k}", 0.5), 3000) for k in (1, 2, 3)]
    murmur = [low(cut("mutant", s, 3.0, 0.8, 0.8, 1.3), 1400) for s in (1, 12.5, 17.5)]
    return place(80, 4, [(bed("water_loop_03", n, None, 1400, 0.65), 0.9), (bed("shipcreak", n, None, 700, 0.7), 0.6), (bed("coldwind", n, None, 500, 0.6), 0.5)], [(creaks, 8, 0.6, 0.5), (chains, 5, 0.5, 0.7), (murmur, 5, 0.55, 0.85)], -30.5)


def amb_deep():
    n = 90 * SR
    groans = [low(cut("girders", s, 5, 0.33, 1.4, 2.2), 700) for s in (2, 20, 44)]
    whales = [cut("whale", s, 6, 0.8, 1.0, 2.5) for s in (1, 12, 21)]
    bubbles = [low(cut("bubbling", s, 2.0, 0.7, 0.3, 0.8), 1600) for s in (12, 50, 90)]
    return place(90, 5, [(bed("underw", n, None, 420, 0.5), 1.0), (bed("rumble", n, None, 260, 0.7), 0.7), (bed("singwind", n, None, 1100, 0.5), 0.25)], [(groans, 5, 0.8, 0.8), (whales, 4, 0.7, 0.85), (bubbles, 8, 0.4, 0.5)], -30, 4.5, 1300)


def amb_submerged():
    n = 40 * SR
    whales = [low(cut("whale", s, 6, 0.65, 1.0, 2.5), 900) for s in (4, 15)]
    return place(40, 6, [(bed("underw", n, None, 700, 0.6), 1.0), (bed("bubbling", n, None, 900, 0.6, 10), 0.6), (bed("rumble", n, None, 200, 0.6), 0.8)], [(whales, 2, 0.9, 0.8)], -27, 4, 900)


# ---------------------------------------------------------------- music

def even(x, target=-21.0, most=4.0, over=4.0):
    """Raise the long quiet stretches of a looping piece, slowly, so that walking in on one still meets music."""
    block = SR // 4
    n = x.shape[1] // block
    level = (x[:, : n * block].reshape(2, n, block) ** 2).mean((0, 2))
    size = int(over * 4) * 2 + 1
    window = np.hanning(size + 2)[1:-1]
    smooth = lambda v: np.convolve(np.pad(v, size // 2, mode="wrap"), window / window.sum(), "valid")
    lift = smooth(np.clip(0.75 * (target - 10 * np.log10(smooth(level) + 1e-9)), 0.0, most))
    at = (np.arange(-1, n + 1) + 0.5) * block
    return x * 10 ** (np.interp(np.arange(x.shape[1]), at, np.r_[lift[-1], lift, lift[0]]) / 20)


def stretch(name, start, end, lap=8.0, hunt=0.0, rms=-22.0, top=None):
    """A length of a recording made to loop: its last seconds lie under its first. With hunt, the end is
    moved by up to that many seconds to where the music best matches the beginning, so the beat holds."""
    x, rate = sf.read(raw_path(name), always_2d=True, start=0)
    x = x.T if x.shape[1] == 2 else np.stack([x[:, 0]] * 2)
    if rate != SR:
        g = math.gcd(rate, SR)
        x = resample_poly(x, SR // g, rate // g, axis=1)
    if top:
        # No better copy of this one exists; the damage done to it lies above here, and little of the music.
        x = filt(x, "low", top)
    a, b, m = int(start * SR), min(int(end * SR), x.shape[1]), int(lap * SR)
    if hunt:
        hop = 512

        def print_of(i, size):
            s = x[:, i: i + size].mean(0)
            f = np.abs(np.fft.rfft(np.lib.stride_tricks.sliding_window_view(s, 2048)[::hop] * np.hanning(2048)))[:, 2:200]
            f = np.log1p(f)
            return np.maximum(np.diff(f, axis=0), 0)

        head = print_of(a, m)
        span = int(hunt * SR)
        field = print_of(b - m - span, m + 2 * span)
        scores = [(field[k: k + len(head)] * head[: len(field[k: k + len(head)])]).sum() / np.sqrt((field[k: k + len(head)] ** 2).sum()) for k in range(len(field) - len(head))]
        b = b - span + int(np.argmax(scores)) * hop
    y = x[:, a:b].copy()
    fade = np.sin(np.linspace(0, np.pi / 2, m))
    out = y[:, : y.shape[1] - m]
    out[:, :m] = out[:, :m] * fade + y[:, -m:] * fade[::-1]
    if not hunt:
        out = even(out / np.sqrt((out ** 2).mean()) * 10 ** (rms / 20))
    out *= 10 ** (rms / 20) / np.sqrt((out ** 2).mean())
    top = np.abs(out)
    return np.where(top > 0.7, np.sign(out) * (0.7 + 0.25 * np.tanh((top - 0.7) / 0.25)), out)


MUSIC = {
    # Two and a half minutes each: a browser unpacks the whole piece before it can play any of it.
    "cellar": ("m_hiraeth", 10, 168), "dock": ("m_ephemera", 19, 177, 8.0, 0.0, -22.0, 6000), "street": ("m_undertow", 32, 190, 8.0, 0.0, -22.0, 5500),
    "market": ("m_ghosts", 30, 188), "archive": ("m_decoherence", 24, 182),
}
FIGHT = {"boss": ("m_juggernaut", 2, 108, 2.5, 4.0, -21.0), "boss_rage": ("m_juggernaut", 112, 206, 2.5, 4.0, -20.0)}

ALL = {**{k: ("music", stretch, v) for k, v in {**MUSIC, **FIGHT}.items()},
       **{k[4:]: ("ambience", v, ()) for k, v in list(globals().items()) if k.startswith("amb_")}}


def render(name):
    kind, make, args = ALL[name]
    data = make(*args)
    data = data.T if data.ndim == 2 else data
    # Browsers and sound cards run at 48 kHz, so the game then has nothing left to convert.
    data = resample_poly(data, 160, 147, axis=0)
    path = OUT / kind / f"{name}.ogg"
    path.parent.mkdir(parents=True, exist_ok=True)
    with sf.SoundFile(path, "w", 48000, 1 if data.ndim == 1 else 2, format="OGG", subtype="VORBIS", compression_level=0.2) as f:
        for i in range(0, len(data), 8192):
            f.write(data[i:i + 8192])
    return f"{kind}/{name}: {len(data) / 48000:.1f} s, peak {20 * math.log10(np.abs(data).max()):.1f} dB, rms {10 * math.log10((data ** 2).mean()):.1f} dB, {path.stat().st_size // 1024} KB"


if __name__ == "__main__":
    mix_sfx.fetch()
    fetch()
    names = [n for n in ALL if not sys.argv[1:] or any(n.startswith(a) for a in sys.argv[1:])]
    with ProcessPoolExecutor(6) as pool:
        for line in pool.map(render, names):
            print(line, flush=True)
