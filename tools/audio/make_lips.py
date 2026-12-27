"""Finds the mouth shape of every moment of every spoken line and writes assets/data/lips.json:
id -> [[second, shape], ...]. Shapes are the letters of src/ui/face.gd.
Usage: python3 tools/audio/make_lips.py <rhubarb program> <lines.json>   (needs ffmpeg)"""
import json, os, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

VOICE, OUT = Path('assets/audio/voice'), Path('assets/data/lips.json')


def lips(item):
    key, (_who, text, _scene) = item
    with tempfile.TemporaryDirectory() as t:
        subprocess.run(['ffmpeg', '-v', 'error', '-i', VOICE / f'{key}.ogg', '-ar', '16000', '-ac', '1', f'{t}/a.wav'], check=True)
        Path(f'{t}/a.txt').write_text(text)
        got = subprocess.run([sys.argv[1], '-f', 'json', '-q', '--threads', '1', '-d', f'{t}/a.txt', f'{t}/a.wav'], check=True, capture_output=True, text=True).stdout
    return key, [[c['start'], c['value']] for c in json.loads(got)['mouthCues']]


with ThreadPoolExecutor(os.cpu_count()) as pool:
    found = dict(pool.map(lips, json.load(open(sys.argv[2])).items()))
OUT.write_text('{\n' + ',\n'.join(f'\t"{k}": {json.dumps(v)}' for k, v in sorted(found.items())) + '\n}\n')
print(len(found), 'lines')
