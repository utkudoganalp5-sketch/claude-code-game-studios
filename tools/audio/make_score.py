"""Composes the story's own music (the brothers' theme, its full version, the merchant's drone)
and cuts the breaths, coughs and sobs heard in its scenes.
Usage: python3 tools/audio/make_score.py <folder of FSD50K wavs>   (needs numpy, scipy, soundfile)"""
import numpy as np
from scipy.signal import fftconvolve
from make_sounds import R, band, edges, hits, hush, level, mix, pitch, pluck, flute, raw, rng, room, write

A4 = 440.0
STEP = {'C': -9, 'D': -7, 'E': -5, 'F': -4, 'F#': -3, 'G': -2, 'A': 0, 'Bb': 1, 'B': 2, 'C#': -8}


def hz(note):
    """'D5' -> its frequency."""
    return A4 * 2 ** ((STEP[note[:-1]] + 12 * (int(note[-1]) - 4)) / 12)


CHORDS = {'Dm': 'D3 A3 D4 F4', 'Bb': 'Bb2 F3 Bb3 D4', 'F': 'F2 C3 A3 C4', 'C': 'C3 G3 C4 E4', 'Gm': 'G2 D3 Bb3 D4', 'A': 'A2 E3 A3 C#4', 'D': 'D3 A3 D4 F#4'}
# Sixteen bars of three beats: the evening game, and what became of it.
BARS = 'Dm Bb F C Dm Gm A Dm Bb F Gm Dm Bb C A D'.split()
# (beat, length, note)
SONG = [(0, 2, 'A4'), (2, 1, 'D5'), (3, 2, 'D5'), (5, 1, 'C5'), (6, 2, 'C5'), (8, 1, 'A4'), (9, 3, 'G4'),
        (12, 2, 'A4'), (14, 1, 'D5'), (15, 2, 'F5'), (17, 1, 'D5'), (18, 1, 'E5'), (19, 1, 'D5'), (20, 1, 'C#5'), (21, 3, 'D5'),
        (24, 2, 'F5'), (26, 1, 'D5'), (27, 2, 'C5'), (29, 1, 'A4'), (30, 2, 'Bb4'), (32, 1, 'G4'), (33, 3, 'A4'),
        (36, 2, 'D5'), (38, 1, 'F5'), (39, 2, 'G5'), (41, 1, 'E5'), (42, 2, 'E5'), (44, 1, 'C#5'), (45, 3, 'D5')]


def strings(freq, seconds, bright=1.0, attack=0.5):
    """A small string section: five players a hair apart, each with a vibrato of their own."""
    t = np.arange(int(seconds * R)) / R
    out = np.zeros((len(t), 2))
    for k in range(5):
        sway = 0.0035 * np.sin(2 * np.pi * (4.7 + 0.25 * k) * t + rng.uniform(0, 6)) * np.clip(t / 0.9, 0, 1)
        ph = 2 * np.pi * np.cumsum(freq * (1 + (k - 2) * 0.0016 + sway)) / R + rng.uniform(0, 6)
        voice = sum(np.sin(h * ph) / h ** (1.9 - 0.45 * bright) for h in range(1, 9) if freq * h < 9000)
        side = 0.2 + 0.15 * k
        out += np.stack([voice * (1 - side), voice * side], 1)
    release = min(0.6, seconds * 0.3)
    return out * np.interp(t, [0, attack, seconds - release, seconds], [0, 1, 0.85, 0])[:, None]


class Score:
    def __init__(self, seconds):
        self.n = int(seconds * R)
        self.line = np.zeros((self.n, 2))

    def put(self, x, at, gain):
        x = np.stack([x, x], 1) if x.ndim == 1 else x
        x = x / (np.abs(x).max() + 1e-9) * gain
        np.add.at(self.line, (int(at * R) + np.arange(len(x))) % self.n, x) # rings round the loop

    def save(self, name, wet=0.5, peak=0.7):
        tail = int(3.2 * R)
        out = self.line.copy()
        for c in (0, 1):
            h = band(rng.standard_normal(tail) * np.exp(-np.arange(tail) / R * 1.7), 150, 4200)
            r = fftconvolve(np.concatenate([self.line[:, c]] * 2), h)[self.n:2 * self.n]
            out[:, c] += r * np.sqrt((self.line ** 2).mean()) / (np.sqrt((r ** 2).mean()) + 1e-9) * wet
        write('loops', name, None, peak, out)


def theme():
    beat = 0.86
    s = Score(48 * beat)
    for b, chord in enumerate(BARS):
        notes = [hz(x) for x in CHORDS[chord].split()]
        for i, k in enumerate((0, 2, 3)): # a lullaby's rocking hand
            s.put(pluck(notes[k], 3.2, 0.8), (b * 3 + i) * beat + rng.uniform(-0.02, 0.02), 0.22 if i else 0.32)
        s.put(strings(notes[1], 3.3 * beat, 0.2, 1.0), b * 3 * beat, 0.09)
    for at, length, note in SONG:
        s.put(pluck(hz(note), 3.0, 0.45), at * beat + rng.uniform(-0.015, 0.02), 0.6)
    s.save('theme', 0.6)


def theme_full():
    beat = 0.92
    s = Score(96 * beat)
    for turn in (0, 1): # first the ney and one low voice, then everybody
        for b, chord in enumerate(BARS):
            at = (turn * 48 + b * 3) * beat
            notes = [hz(x) for x in CHORDS[chord].split()]
            swell = (0.16, 0.2 + 0.012 * b)[turn]
            for k, f in enumerate(notes):
                s.put(strings(f, 3.25 * beat, 0.35 + 0.5 * turn, 0.7), at, swell * (1.2 if k == 0 else 0.75))
            for i, k in enumerate((0, 2, 3)):
                s.put(pluck(notes[k] * (1 + turn * (i > 0)), 3.0, 0.7), at + i * beat, 0.2)
            if turn:
                low = strings(notes[0] / 2, 3.2 * beat, 0.4, 0.3)
                s.put(low, at, 0.3)
                if b % 2 == 0:
                    drum = band(rng.standard_normal(int(1.4 * R)), 35, 100) * np.exp(-np.arange(int(1.4 * R)) / R * 4)
                    s.put(drum, at, 0.5)
        for at, length, note in SONG:
            when = (turn * 48 + at) * beat
            if turn == 0:
                s.put(flute(hz(note), length * beat + 0.45), when, 0.42)
            else:
                s.put(strings(hz(note), length * beat + 0.4, 1.0, 0.18), when, 0.5)
                s.put(strings(hz(note) / 2, length * beat + 0.4, 0.7, 0.22), when, 0.34)
                s.put(flute(hz(note), length * beat + 0.3), when, 0.2)
    s.save('theme_full', 0.65, 0.8)


def dark():
    s = Score(24)
    t = np.arange(s.n) / R
    for f, g in ((36.7, 1.0), (55.0, 0.5), (73.4 * 2 ** (1 / 12), 0.35), (110 * 2 ** (6 / 12), 0.12)):
        f = round(f * 24) / 24
        x = np.sin(2 * np.pi * f * t) + 0.4 * np.sin(4 * np.pi * f * t)
        s.line += np.stack([x, x], 1) * g * 0.22 * (0.7 + 0.3 * np.sin(2 * np.pi * t / 12))[:, None]
    for at in range(0, 24, 2): # a slow heart
        for off, g in ((0, 0.6), (0.34, 0.38)):
            s.put(band(rng.standard_normal(int(0.5 * R)), 35, 90) * np.exp(-np.arange(int(0.5 * R)) / R * 11), at + off, g)
    for at, note in ((1, 'D3'), (7, 'Bb2'), (13, 'D3'), (19, 'C#3')):
        s.put(strings(hz(note), 5.5, 0.9, 2.2), at, 0.2)
        s.put(strings(hz(note) * 2 ** (1 / 12), 5.0, 0.9, 2.6), at + 0.4, 0.09)
    s.save('dark', 0.5)


def loudest(x, seconds, lead=0.08):
    """The stretch of a recording round its loudest moment."""
    w = int(0.05 * R)
    e = np.convolve(x ** 2, np.ones(w), 'same')
    at = max(0, int(np.argmax(e)) - int(lead * R) - int(seconds * R * 0.3))
    return x[at:at + int(seconds * R)]


def people():
    write('sfx', 'cough', room(edges(band(loudest(hush(raw('395199')), 1.9), 90, 8000), 0.02, 0.3), 0.7, 0.1), 0.5)
    write('sfx', 'breath', room(edges(band(loudest(hush(raw('363586')), 0.9), 120, 9000), 0.03, 0.25), 0.6, 0.08), 0.3)
    write('sfx', 'sob', room(edges(band(loudest(hush(raw('157163')), 1.6), 110, 8000), 0.05, 0.4), 0.6, 0.08), 0.3)
    n = int(4.2 * R)
    blow = band(raw('256862', 2, 6.2), 60, 4200)[:n]
    write('sfx', 'gust', blow * np.interp(np.arange(len(blow)) / R, [0, 1.4, 2.2, 4.2], [0, 1, 0.8, 0]) ** 1.4, 0.7)


for part in (theme, theme_full, dark, people):
    part()
    print(part.__name__, 'done', flush=True)
