"""Packs Godot's web export into a folder a static host can serve, engine compressed.
--steady: the game looks after its own sharpness and says when its first scene is there.
Run: python3 -I tools/web_page/web_page.py build/web build/page"""
import gzip, json, pathlib, shutil, sys

src, out = map(pathlib.Path, sys.argv[1:3])
steady = "true" if "--steady" in sys.argv else "false"
PART = 24 * 1024 * 1024
out.mkdir(parents=True, exist_ok=True)
sizes = {}
for name in ("index.wasm", "index.pck"):
    raw = (src / name).read_bytes()
    packed = gzip.compress(raw, 9, mtime=0)
    # A host may refuse files over 32 MiB, so a big one is cut and joined again by the page.
    parts = [packed[i:i + PART] for i in range(0, len(packed), PART)]
    for i, part in enumerate(parts):
        (out / f"{name.replace('.', '-')}-{i + 1}.bin").write_bytes(part)
    sizes[name] = [len(raw), len(packed), len(parts)]
for name in ("index.js", "index.audio.worklet.js", "index.audio.position.worklet.js"):
    shutil.copy(src / name, out / name)
shutil.copy(pathlib.Path(__file__).with_name("dawn.webp"), out)
page = pathlib.Path(__file__).with_name("web_page.html").read_text()
(out / "index.html").write_text(page.replace("__SIZES__", json.dumps(sizes)).replace("__STEADY__", steady))
print({k: v for k, v in sizes.items()})
