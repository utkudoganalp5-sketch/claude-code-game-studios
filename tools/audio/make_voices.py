"""Turns raw spoken lines into the game's voices: trims, gives each speaker a timbre, evens the level.
Usage: python3 tools/audio/make_voices.py <folder with <id>.wav> <lines.json> <ends.json>   (needs ffmpeg, numpy, soundfile)
lines.json: id -> [speaker, text, scene]. ends.json: id -> second at which the last word ends, from
speech recognition; the voice model leaves a swell of noise after it, behind a short silence.
The id is the first 10 letters of the line's md5, as SoundBank.voice_path has it."""
import json, subprocess, sys, tempfile
from pathlib import Path
import numpy as np
import soundfile as sf

RAW, LINES, ENDS = Path(sys.argv[1]), json.load(open(sys.argv[2])), json.load(open(sys.argv[3]))
OUT = Path('assets/audio/voice'); OUT.mkdir(parents=True, exist_ok=True)
R = 44100


def tone(pitch, speed=1.0, extra=''):
    return f'aresample={R},asetrate={int(R * pitch)},aresample={R},atempo={speed / pitch:.4f}' + (',' + extra if extra else '')


ROOM = 'aecho=0.95:0.25:31|67:0.07|0.04'   # a hint of space, so nobody sounds shut in a booth
SPEAKER = { # the voices are left as they are, apart from a child's size and the two that are not human
    'narrator': 'atempo=0.93,' + ROOM,
    'hero': ROOM,
    'kerem': tone(1.13) + ',' + ROOM,
    'merchant': tone(0.97) + ',' + ROOM,
    'weigher': tone(0.8, 0.94, 'bass=g=4:f=110,aecho=0.9:0.4:70|150:0.2|0.12'),
    'echo': tone(1.08, 0.94, 'chorus=0.7:0.6:38|55:0.3|0.25:0.3|0.25:2|2.4,aecho=0.9:0.5:210|420:0.26|0.15'),
    'whisper': tone(1.12, 0.92, 'highpass=f=220,aecho=0.85:0.6:180|390|700:0.28|0.2|0.13'),
}
LOUD = 0.125  # the level of every line where it is spoken
for key, (who, text, _scene) in LINES.items():
    d, r = sf.read(RAW / f'{key}.wav')
    w = r // 100
    e = np.array([np.sqrt((d[i:i + w] ** 2).mean()) for i in range(0, len(d) - w, w)])
    last = int(ENDS[key] * 100)
    e = e[:max(1, last - 10) + int(np.argmin(e[max(1, last - 10):last + 70]))]
    loud = np.where(e > e.max() * 0.03)[0]
    d = d[max(0, loud[0] - 6) * w:min(len(e), loud[-1] + 14) * w]
    with tempfile.TemporaryDirectory() as t:
        sf.write(f'{t}/a.wav', np.concatenate([d, np.zeros(int(0.35 * r))]), r)
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', f'{t}/a.wav', '-af', SPEAKER[who] + ',highpass=f=70', '-ar', str(R), '-ac', '1', f'{t}/b.wav'], check=True)
        d, r = sf.read(f'{t}/b.wav')
    e = np.sqrt((d[:len(d) // 441 * 441].reshape(-1, 441) ** 2).mean(1)); d *= LOUD / np.sqrt((e[e > e.max() * .12] ** 2).mean())
    d = np.where(np.abs(d) > .6, np.sign(d) * (.6 + .3 * np.tanh((np.abs(d) - .6) / .3)), d)
    d[-int(0.12 * r):] *= np.linspace(1, 0, int(0.12 * r))
    with sf.SoundFile(OUT / f'{key}.ogg', 'w', r, 1, format='OGG', subtype='VORBIS') as f:
        for k in range(0, len(d), 8192):
            f.write(d[k:k + 8192])
print(len(LINES), 'lines')
