"""Cuts the free-use (CC0) recordings into the game's sounds and composes its music.
Usage: python3 tools/audio/make_sounds.py <folder of FSD50K wavs>   (needs numpy, scipy, soundfile)
Writes assets/audio/sfx/*.ogg and assets/audio/loops/*.ogg. Sources: assets/audio/CREDITS.md."""
import sys
from pathlib import Path
import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt, resample_poly, fftconvolve, stft, istft

RAW = Path(sys.argv[1])
OUT = Path('assets/audio')
R = 44100
rng = np.random.default_rng(3)


def raw(name, a=0.0, b=None):
    d, r = sf.read(RAW / f'{name}.wav', always_2d=True)
    m = d.mean(1)
    if r != R:
        m = resample_poly(m, R, r)
    return m[int(a * R):None if b is None else int(b * R)].copy()


def band(x, low=None, high=None):
    if low:
        x = sosfilt(butter(2, low, 'high', fs=R, output='sos'), x)
    if high:
        x = sosfilt(butter(2, high, 'low', fs=R, output='sos'), x)
    return x


def hush(x, amount=1.6):
    """Takes away the steady hiss of a quiet recording."""
    _, _, z = stft(x, R, nperseg=1024)
    mag = np.abs(z)
    floor = np.percentile(mag, 12, axis=1, keepdims=True) * amount
    z *= np.clip((mag - floor) / (mag + 1e-9), 0.03, 1)
    return istft(z, R, nperseg=1024)[1][:len(x)]


def pitch(x, by):
    """Slower and deeper below 1, as a tape would."""
    n = int(len(x) / by)
    return np.interp(np.arange(n) * by, np.arange(len(x)), x)


def edges(x, i=0.004, o=0.05):
    i, o = max(1, int(i * R)), max(1, min(len(x), int(o * R)))
    x = x.copy()
    x[:i] *= np.linspace(0, 1, i)
    x[-o:] *= np.linspace(1, 0, o) ** 1.5
    return x


def level(x, peak):
    return x / (np.abs(x).max() + 1e-9) * peak


def mix(*parts):
    n = max(int(at * R) + len(x) for at, _, x in parts)
    out = np.zeros(n)
    for at, gain, x in parts:
        k = int(at * R)
        out[k:k + len(x)] += level(x, 1.0) * gain
    return out


def room(x, seconds=1.4, wet=0.25, dark=3500):
    n = int(seconds * R)
    tail = band(rng.standard_normal(n) * np.exp(-np.arange(n) / R * 5.0 / seconds), 120, dark)
    tail /= np.sqrt((tail ** 2).sum())
    return np.concatenate([x, np.zeros(n - 1)]) + wet * 2.0 * fftconvolve(x, tail)


def write(folder, name, x, peak=0.8, stereo=None):
    data = level(x, peak) if stereo is None else stereo / (np.abs(stereo).max() + 1e-9) * peak
    (OUT / folder).mkdir(parents=True, exist_ok=True)
    # In blocks: libsndfile's Vorbis writer can crash on one long write.
    with sf.SoundFile(OUT / folder / f'{name}.ogg', 'w', R, 1 if data.ndim == 1 else 2, format='OGG', subtype='VORBIS') as f:
        for k in range(0, len(data), 8192):
            f.write(data[k:k + 8192])


def hits(x, count, length, apart=0.28):
    """The loudest separate hits in a recording of steps."""
    w = 256
    e = np.array([np.sqrt((x[i:i + w] ** 2).mean()) for i in range(0, len(x) - w, w)])
    rise = np.maximum(0, e[1:] - e[:-1])
    found = []
    for i in np.argsort(-rise):
        at = max(0, i * w - int(0.012 * R))
        if all(abs(at - f) > apart * R for f in found) and at + int(length * R) < len(x):
            found.append(at)
        if len(found) == count:
            break
    return [x[a:a + int(length * R)] for a in sorted(found)]


def loop(x, seconds, seam=1.5):
    n, s = int(seconds * R), int(seam * R)
    x = x[:n + s]
    n = len(x) - s
    t = np.linspace(0, np.pi / 2, s)
    out = x[:n].copy()
    out[:s] = x[:s] * np.sin(t) + x[n:n + s] * np.cos(t)
    return out


def longer(x, seconds, piece=1.6):
    """A long bed from a short recording: overlapping pieces from random places, each a little
    slower or faster, so the ear finds no repeat."""
    out, k = np.zeros(int((seconds + piece) * R)), 0
    x = level(x, 1.0)
    while k < int(seconds * R):
        take = pitch(x, rng.uniform(0.9, 1.1))
        n = min(int(piece * R), len(take))
        at = rng.integers(0, len(take) - n + 1)
        out[k:k + n] += (take[at:at + n] * np.sin(np.linspace(0, np.pi, n)))[:len(out) - k]
        k += n // 2
    return out[int(piece * R / 2):int(seconds * R)]


def noise(seconds):
    return rng.standard_normal(int(seconds * R))


def steps():
    walks = hits(band(hush(raw('335181')), 90, 7000), 3, 0.26) + hits(band(raw('398778'), 90, 6500), 3, 0.26)
    for i, s in enumerate(walks):
        body = band(noise(0.09), 50, 160) * np.exp(-np.arange(int(0.09 * R)) / R * 45)
        write('sfx', f'step_{i + 1}', edges(mix((0, 0.8, s), (0.01, 0.35, body)), 0.003, 0.09), 0.42)
        write('sfx', f'soft_step_{i + 1}', edges(band(s, 60, 2200), 0.02, 0.12), 0.16)


def body():
    for i, n in enumerate(['59995', '60002', '427823']):
        write('sfx', f'swing_{i + 1}', edges(band(pitch(raw(n), 0.8), 100, 6000), 0.005, 0.08), 0.5)
    write('sfx', 'jump', edges(mix((0, 0.7, band(pitch(raw('60002'), 0.7), 80, 2500)), (0, 0.6, raw('166510'))), 0.005, 0.1), 0.3)
    write('sfx', 'land', edges(mix((0, 0.9, band(raw('346692', 0.55), 40, 2600)), (0.0, 0.6, raw('223154'))), 0.003, 0.2), 0.55)
    write('sfx', 'roll', edges(mix((0, 0.8, band(raw('346694', 0.5), 40, 3000)), (0.05, 0.6, band(raw('335181', 5.2, 5.75), 150, 5000))), 0.01, 0.2), 0.45)
    write('sfx', 'hurt', edges(mix((0, 0.9, raw('344407', 0.06)), (0, 0.7, band(raw('346695', 0.75), 40, 1800))), 0.003, 0.15), 0.6)
    write('sfx', 'death', room(edges(mix((0, 1.0, band(raw('346693', 0.95), 35, 2500)), (0.1, 0.4, raw('318077', 0.4)), (0.15, 0.45, band(raw('335181', 5, 7.2), 200, 4500))), 0.003, 0.6), 1.2, 0.2), 0.7)


def foes():
    for i, (n, by) in enumerate([('389615', 0.72), ('389617', 0.66)]):
        write('sfx', f'growl_{i + 1}', room(edges(mix((0, 0.45, band(pitch(hush(raw(n), 2.6), by), 50, 1500)), (0, 1.0, band(pitch(raw('185069', 12.4 + i * 2.2, 13.6 + i * 2.2), 0.62), 40, 1800))), 0.03, 0.4), 0.8, 0.15), 0.7)
    write('sfx', 'wake', room(edges(mix((0, 1.0, band(pitch(raw('276577', 0.4, 2.2), 0.75), 60, 2600)), (0.1, 0.6, band(raw('335181', 4, 6), 300, 6000))), 0.25, 0.7), 1.2, 0.25), 0.6)
    write('sfx', 'thud', edges(mix((0, 1.0, band(raw('346695', 0.75), 40, 2200)), (0, 0.5, band(raw('144945', 0.3, 0.6), 200, 5000))), 0.002, 0.15), 0.6)
    write('sfx', 'burn', room(edges(mix((0, 1.0, raw('237402', 0.0, 0.8)), (0, 0.7, band(raw('346693', 0.95), 40, 1500)), (0.02, 0.5, band(pitch(hush(raw('389638')), 0.8), 80, 3500))), 0.002, 0.4), 0.8, 0.15), 0.65)
    sand = band(noise(2.2), 1200, 7500) * np.interp(np.arange(int(2.2 * R)) / R, [0, 0.15, 0.7, 2.2], [0, 1, 0.5, 0]) * (0.7 + 0.3 * np.sin(np.arange(int(2.2 * R)) / R * 38))
    write('sfx', 'dissolve', room(edges(mix((0, 0.5, sand), (0, 1.0, band(pitch(raw('276577', 2.2, 4.6), 0.8), 80, 2500))), 0.02, 0.8), 1.5, 0.3), 0.6)
    pull = pitch(raw('276577', 1.4, 4.2), 0.55)[::-1]
    write('sfx', 'pull', room(edges(band(pull, 60, 1800), 0.3, 0.3), 1.0, 0.3), 0.5)
    chain = hush(raw('189223', 0, 1.6))
    write('sfx', 'chain', room(edges(band(pitch(chain, 0.85), 200, 7000), 0.01, 0.4), 1.0, 0.2), 0.45)


def world():
    scrape = hush(raw('390858'), 1.3)
    grind = np.tile(edges(scrape, 0.2, 0.2), 2)
    write('sfx', 'stone', edges(mix((0, 1.0, band(pitch(grind, 0.6), 60, 3000)), (0, 0.5, band(raw('428981', 0, 1.4), 80, 2000))), 0.05, 0.3)[:int(0.9 * R)], 0.5)
    gate = band(pitch(raw('336888', 0.15, 2.4), 0.6), 35, 2400)
    write('sfx', 'gate', room(edges(mix((0, 1.0, gate), (1.5, 0.8, band(raw('369981', 0.2, 1.4), 30, 1500))), 0.05, 0.6), 1.5, 0.25), 0.7)
    write('sfx', 'crumble', edges(mix((0, 0.9, band(raw('132929', 0.6, 2.4), 150, 7000)), (0, 0.5, raw('135446', 1.2, 2.0))), 0.01, 0.6), 0.5)
    boom = band(pitch(raw('334228', 10.0, 12.2), 0.7), 25, 900)
    write('sfx', 'quake', room(edges(mix((0, 1.0, boom), (0, 0.9, band(raw('369981', 0.2, 1.5), 30, 1400)), (0.05, 0.45, band(raw('132929', 0.5, 2.2), 200, 5000))), 0.002, 0.8), 1.5, 0.2), 0.9)
    write('sfx', 'jars', room(edges(mix((0, 1.0, band(raw('164330', 0, 1.8), 200, 9000)), (0.35, 0.7, band(pitch(raw('164330', 0, 1.8), 0.8), 200, 7000)), (0.8, 0.5, band(pitch(raw('164330', 0, 1.8), 1.15), 200, 9000))), 0.002, 0.8), 1.6, 0.3), 0.6)
    write('sfx', 'whisper', room(band(raw('144904', 0.5, 3.5), 300, 6000) * np.hanning(int(3.0 * R)), 2.0, 0.5), 0.3)
    ring = sum(np.sin(2 * np.pi * f * np.arange(int(2.6 * R)) / R) * np.exp(-np.arange(int(2.6 * R)) / R * d) * g
               for f, d, g in [(523, 2.2, 1), (1391, 3.0, 0.5), (2703, 4.5, 0.3), (4419, 7.0, 0.16), (526, 2.0, 0.7)])
    write('sfx', 'mirror', room(edges(mix((0, 0.35, band(raw('119844', 0, 0.5), 300, 9000)), (0, 0.9, ring)), 0.002, 0.8), 1.8, 0.3), 0.45)


NOTE = {n: 146.83 * 2 ** (s / 12) for n, s in {'D': 0, 'Eb': 1, 'F#': 4, 'G': 5, 'A': 7, 'Bb': 8, 'C': 10, "D'": 12, "Eb'": 13, "F#'": 16, "G'": 17, "A'": 19, 'A,': -5, 'G,': -7, 'D,': -12}.items()}


def pluck(freq, seconds=2.6, soft=0.5):
    """An oud-like string (Karplus-Strong) with a wooden body."""
    n = int(R / freq)
    line = band(rng.uniform(-1, 1, n), None, 5200 - 2400 * soft)
    pick = int(n * 0.18)
    line = line - np.roll(line, pick)
    out = np.empty(int(seconds * R))
    for i in range(0, len(out), n):
        k = min(n, len(out) - i)
        out[i:i + k] = line[:k]
        line = 0.9965 * (0.5 * line + 0.5 * np.roll(line, 1))
    shape = np.exp(-np.arange(len(out)) / R * 1.1)
    return edges(out * shape + 0.4 * band(out * shape, 170, 420), 0.002, 0.4)


def flute(freq, seconds, breath=0.12):
    """A ney: breathy, with a slow vibrato that grows."""
    t = np.arange(int(seconds * R)) / R
    bend = 0.012 * np.exp(-t * 7) + 0.006 * np.sin(t * 2 * np.pi * 4.6) * np.clip(t / 1.2 - 0.3, 0, 1)
    ph = 2 * np.pi * np.cumsum(freq * (1 - bend)) / R
    air = band(rng.standard_normal(len(t)), freq * 0.9, freq * 3.2)
    x = np.sin(ph) + 0.34 * np.sin(2 * ph + 0.4) + 0.12 * np.sin(3 * ph) + breath * 2.2 * air * (0.6 + 0.4 * np.sin(ph))
    return x * np.interp(t, [0, 0.18, seconds - 0.5, seconds], [0, 1, 0.75, 0])


def pad(freqs, seconds):
    t = np.arange(int(seconds * R)) / R
    x = np.zeros((len(t), 2))
    for f in freqs:
        for side in (0, 1):
            for d in (-0.4, 0.3):
                # Whole cycles only, so the loop has no seam.
                ff = round((f + d * (1 + side)) * seconds) / seconds
                x[:, side] += np.sin(2 * np.pi * ff * t + rng.uniform(0, 6)) + 0.35 * np.sin(4 * np.pi * ff * t + rng.uniform(0, 6)) + 0.12 * np.sin(6 * np.pi * ff * t)
    return x * (0.75 + 0.25 * np.sin(2 * np.pi * t / seconds * 2))[:, None]


def tune(name, seconds, drone, strings, winds, beat, string_gain, wind_gain, pulse=()):
    n = int(seconds * R)
    line = np.zeros(n)

    def put(x, at, gain):
        idx = (int(at * R) + np.arange(len(x))) % n # what rings past the end returns at the start
        np.add.at(line, idx, x * gain)
    for at, note, soft in strings:
        put(level(pluck(NOTE[note], 3.0, soft), 1), at * beat + rng.uniform(-0.015, 0.015), string_gain * (1.1 - 0.5 * soft))
    for at, length, note in winds:
        put(level(flute(NOTE[note], length * beat), 1), at * beat, wind_gain)
    for at in pulse:
        thump = band(rng.standard_normal(int(0.6 * R)), 40, 110) * np.exp(-np.arange(int(0.6 * R)) / R * 9)
        put(level(thump, 1), at * beat, 0.55)
    wet = [fftconvolve(np.concatenate([line, line]), h)[n:2 * n] for h in
           [band(rng.standard_normal(int(2.8 * R)) * np.exp(-np.arange(int(2.8 * R)) / R * 1.9), 150, 3800) for _ in range(2)]]
    wet = np.stack(wet, 1)
    wet *= np.sqrt((line ** 2).mean()) / (np.sqrt((wet ** 2).mean()) + 1e-9)
    bed = pad([f for f in drone], seconds)
    bed *= 0.10 / np.sqrt((bed ** 2).mean())
    full = np.stack([line, line], 1) * 0.8 + wet * 0.6
    full *= 0.10 / np.sqrt((full ** 2).mean())
    write('loops', name, None, 0.7, bed + full)


def music():
    d = 146.83
    tune('music_calm', 48.0, [d / 2, d * 0.75, d], [(0, 'D', .5), (3, 'A,', .7), (4, 'D', .4), (5, 'Eb', .5), (6, 'F#', .3), (10, 'Eb', .5), (11, 'D', .6), (16, 'G', .4), (17, 'F#', .4), (18, 'Eb', .5), (19, 'D', .5), (24, 'A', .3), (25.5, 'G', .5), (26, 'F#', .4), (27, 'G', .5), (32, 'D', .6), (36, 'Eb', .6), (37, 'D', .6), (43, 'A,', .7)],
         [(7, 3, "D'"), (12, 1, 'C'), (13, 3, 'Bb'), (20, 1.5, 'A'), (21.5, 2.5, 'G'), (28, 1.5, "Eb'"), (29.5, 1, "D'"), (30.5, 1, 'C'), (31.5, 4, 'A'), (38, 2, 'G'), (40, 1, 'F#'), (41, 4, 'D')], 1.0, 0.8, 0.42)
    night = [(b * 8 + o, nn, s) for b in range(8) for o, nn, s in ([(0, 'D,', .3), (3, 'D', .7), (4, 'A,', .5), (6, 'Eb', .6)] if b % 2 == 0 else [(0, 'D,', .3), (2, 'G,', .6), (4, 'A,', .5), (7, 'F#', .7)])]
    tune('music_night', 48.0, [d / 2, d / 2 * 2 ** (8 / 12), d], night, [(8, 6, 'A'), (14, 2, 'Bb'), (16, 7, 'G'), (32, 5, "D'"), (37, 3, 'C'), (40, 7, 'A'), (50, 3, 'G'), (53, 2, 'F#'), (55, 6, 'D')], 0.75, 0.7, 0.4, [b * 8 + o for b in range(8) for o in (0, 5)])
    tune('music_danger', 24.0, [d / 2, d / 2 * 2 ** (1 / 12), d * 2 ** (6 / 12) / 2], [(i * 2 + 1, nn, .2) for i, nn in enumerate(['D,', 'D,', 'Eb', 'D,', 'D,', 'D,', 'Eb', 'F#', 'D,', 'D,', 'Eb', 'D,', 'D,', 'G,', 'A,', 'Eb', 'D,', 'D,', 'Eb', 'D,', 'D,', 'F#', 'Eb', 'D,'])],
         [], 0.5, 0.8, 0.3, [i for i in range(48) if i % 8 in (0, 3, 6)])
    for name, notes in {'chime': ['D', 'A', "D'", "F#'"], 'wrong': ['D,', 'Eb', 'A,'], 'heart': ['D,', 'A,', 'D', 'F#', 'A', "D'"]}.items():
        write('sfx', name, room(mix(*[(i * 0.16, 1.0, pluck(NOTE[k], 2.4, 0.5)) for i, k in enumerate(notes)]), 2.4, 0.4), 0.5)


def air():
    write('loops', 'wind', loop(band(raw('256862', 1.5), 45, 3200), 20, 2.5), 0.6)
    write('loops', 'storm', loop(longer(band(mix((0, 1.0, raw('113175')), (0, 0.8, band(raw('256862', 12, 19.9), 60, 5000))), 60, 6000), 20, 4.0), 16.0, 1.5), 0.75)
    write('loops', 'night', loop(mix((0, 1.0, band(raw('45642'), 60, 1800)), (0, 0.10, band(raw('129678', 0, 11), 2500, 9000))), 9.0, 1.5), 0.5)
    write('loops', 'fire', loop(longer(raw('188038'), 18), 15.0, 1.5), 0.5)
    grit = band(noise(2.6), 900, 6500) * (0.75 + 0.25 * band(noise(2.6), None, 9) * 12).clip(0.2, 1.4)
    write('loops', 'sand', loop(grit, 2.0, 0.5), 0.5)



def well():
    old = pitch(raw('76405'), 0.72)
    write('sfx', 'bell', room(edges(mix((0, 1.0, band(old, 60, 6000)), (0, 0.35, band(raw('352632', 0.4, 7.4), 80, 3000) * np.exp(-np.arange(int(7.0 * R)) / R * 0.7))), 0.002, 1.5), 2.6, 0.35), 0.7)
    small = pitch(raw('76405'), 1.25)
    write('sfx', 'bell_small', room(edges(mix((0, 1.0, band(small, 150, 8000)), (0, 0.4, band(raw('350707', 0, 1.2), 200, 8000))), 0.002, 0.8), 2.0, 0.3), 0.55)
    back = room(edges(band(raw('76405'), 60, 3500), 0.002, 0.6), 1.6, 0.4)[:int(1.5 * R)][::-1]
    write('sfx', 'forget', edges(mix((0, 1.0, back), (1.0, 0.45, band(raw('346695', 0.75), 40, 1200))), 0.05, 0.25), 0.55)
    n = int(26 * R)
    t = np.arange(n) / R
    hum = sum(np.sin(2 * np.pi * f * t + 1.5 * np.sin(2 * np.pi * v * t)) * g for f, v, g in [(55, 1 / 13, 1), (82.5, 1 / 8, 0.5), (110.6, 1 / 26, 0.3)]) * 0.09
    bed = hum + 0.05 * level(band(rng.standard_normal(n), 60, 420), 1.0)
    drops = [raw('387904', 0.0, 0.45), raw('387904', 1.95, 2.45), raw('387904', 3.45, 3.95)]
    at = 0.6
    while at < 24:
        drop = room(edges(band(pitch(drops[rng.integers(3)], rng.uniform(0.7, 1.3)), 250, 7000), 0.002, 0.1), 2.2, 0.6)
        k = int(at * R)
        m = min(len(drop), n - k)
        bed[k:k + m] += level(drop, rng.uniform(0.12, 0.4))[:m]
        at += rng.uniform(0.7, 2.6)
    write('loops', 'deep', loop(bed, 24, 1.8), 0.5)
    kids = room(band(raw('422153'), 250, 3200), 1.6, 0.7)
    birds = longer(band(raw('427369', 0, 11), 1200, 9000), 22, 3.0)
    write('loops', 'village', loop(mix((0, 0.8, birds[:int(20 * R)]), (1.5, 0.55, kids), (13.0, 0.3, edges(kids[:int(5 * R)], 0.5, 1.0))), 18, 1.8), 0.5)


if __name__ == '__main__':
    for part in (steps, body, foes, world, air, music, well):
        part()
        print(part.__name__, 'done', flush=True)
