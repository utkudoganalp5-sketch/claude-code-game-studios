"""Packs Godot's web export into a folder a static host can serve, engine compressed.
--steady: the game looks after its own sharpness and says when its first scene is there.
Run: python3 -I tools/web_page/web_page.py build/web build/page"""
import gzip, json, pathlib, shutil, sys

src, out = map(pathlib.Path, sys.argv[1:3])
steady = "true" if "--steady" in sys.argv else "false"
out.mkdir(parents=True, exist_ok=True)
sizes = {}
for name in ("index.wasm", "index.pck"):
    raw = (src / name).read_bytes()
    packed = gzip.compress(raw, 9, mtime=0)
    (out / (name.replace(".", "-") + ".bin")).write_bytes(packed)
    sizes[name] = [len(raw), len(packed)]
for name in ("index.js", "index.audio.worklet.js", "index.audio.position.worklet.js"):
    shutil.copy(src / name, out / name)
shutil.copy(pathlib.Path(__file__).with_name("dawn.webp"), out)
page = pathlib.Path(__file__).with_name("web_page.html").read_text()
(out / "index.html").write_text(page.replace("__SIZES__", json.dumps(sizes)).replace("__STEADY__", steady))
print({k: v for k, v in sizes.items()})
