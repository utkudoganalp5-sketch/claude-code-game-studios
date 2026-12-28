"""Records the characters' lines with ElevenLabs. The narrator keeps the voice it has.
Usage: python3 tools/audio/record_elevenlabs.py <raw folder> <voices.json> [--only hero,kerem] [--dry]
voices.json: speaker -> voice id, for example {"hero": "...", "kerem": "...", "merchant": "..."}.
The key is never handled here: the environment adds it to every request to api.elevenlabs.io.
Writes <id>.wav and ends.json; then run make_voices.py <raw folder> <raw folder>/lines.json <raw folder>/ends.json."""
import json, subprocess, sys, time, urllib.error, urllib.request
from pathlib import Path
import soundfile as sf

URL = 'https://api.elevenlabs.io/v1/text-to-speech/%s?output_format=mp3_44100_128'
MODEL = 'eleven_v3'
# How each mood of the story is asked for. The tags are read as direction, not spoken.
TAGS = {'calm': '', 'tender': '[softly] ', 'sad': '[sorrowful] ', 'afraid': '[scared] ', 'stern': '[firmly] ', 'sly': '[mischievously] ', 'cry': '[crying] '}
ALWAYS = {'whisper': '[whispers] '}

raw, voices = Path(sys.argv[1]), json.load(open(sys.argv[2]))
only = sys.argv[sys.argv.index('--only') + 1].split(',') if '--only' in sys.argv else list(voices)
raw.mkdir(parents=True, exist_ok=True)
lines = {k: v for k, v in json.load(open(Path(__file__).with_name('lines.json'))).items() if v[0] in only and v[0] in voices}
ends, letters = {}, 0
for key, (who, text, _scene, *mood) in lines.items():
    said = ALWAYS.get(who, '') + TAGS.get(mood[0] if mood else '', '') + text
    letters += len(said)
    if '--dry' in sys.argv:
        print(who, '|', said)
        continue
    wav = raw / f'{key}.wav'
    if not wav.exists(): # a line already paid for is not asked for again
        ask = urllib.request.Request(URL % voices[who], json.dumps({'text': said, 'model_id': MODEL, 'voice_settings': {'stability': 0.5}}).encode(), {'Content-Type': 'application/json'})
        for attempt in range(4):
            try:
                mp3 = urllib.request.urlopen(ask, timeout=90).read()
                break
            except urllib.error.HTTPError as wrong:
                if wrong.code not in (429, 500, 503) or attempt == 3:
                    sys.exit(f'{key}: {wrong.code} {wrong.read()[:300]!r}')
                time.sleep(3 * 2 ** attempt)
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', '-', '-ac', '1', str(wav)], input=mp3, check=True)
    ends[key] = sf.info(wav).duration
if '--dry' not in sys.argv:
    json.dump(ends, open(raw / 'ends.json', 'w'))
    json.dump(lines, open(raw / 'lines.json', 'w'), ensure_ascii=False)
print(len(lines), 'lines,', letters, 'letters')
