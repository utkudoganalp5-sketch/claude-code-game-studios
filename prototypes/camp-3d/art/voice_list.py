"""Which sounds each place needs, so that they are unpacked before play. Run from the project: python art/voice_list.py"""
import glob, hashlib, json, os, re
out = {"": sorted(os.path.basename(f)[:-4] for f in glob.glob("audio/*.ogg") if not re.search("music|theme|night|wind|storm|fire|village", f))}
for f in sorted(glob.glob("src/place_*.gd")):
    said = re.findall(r'"((?:[^"\\\\]|\\\\.)*)"', open(f).read())
    out[os.path.basename(f)[6:-3]] = ["voice/" + h for h in dict.fromkeys(hashlib.md5(s.encode()).hexdigest()[:10] for s in said) if os.path.exists("audio/voice/" + h + ".ogg")]
for k in ("evening", "court", "weigh", "voice", "storm"): out[k].append("theme")
json.dump(out, open("data/voices.json", "w"), indent=1)
print({k: len(v) for k, v in out.items()}, "of", len(glob.glob("audio/voice/*.ogg")))
