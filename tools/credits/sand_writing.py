"""Writes the farewell's words as finger strokes, for the sand at the end of the game.
Run: python3 -I tools/credits/sand_writing.py <folder with HersheyFonts> "<studio name>"
The letters are Dr. A. V. Hershey's script, from the PyPI package Hershey-Fonts (MIT)."""
import json, math, pathlib, sys

sys.path.insert(0, sys.argv[1])
from HersheyFonts import HersheyFonts

OUT = pathlib.Path("assets/data/farewell.json")
WIDTH, HEIGHT, STEP, MOST = 760.0, 400.0, 5.0, 860
BASE = {"ğ": "g", "Ğ": "G", "ü": "u", "Ü": "U", "ş": "s", "Ş": "S", "ı": "i", "İ": "I", "ç": "c", "Ç": "C", "ö": "o", "Ö": "O"}
font = HersheyFonts()
font.load_default_font("scripts")


def strokes_of(text):
    lines = []
    x = 0.0
    for letter in text:
        glyph = font.all_glyphs[BASE.get(letter, letter)]
        part = [[(px - glyph.left_offset + x, py) for px, py in stroke] for stroke in glyph.strokes]
        if letter == "ı":
            part = part[1:] if len(part) > 1 else part  # its dot comes first
        body = [p for stroke in part for p in stroke]
        if letter in BASE and body:
            left, right = min(p[0] for p in body), max(p[0] for p in body)
            top = min(p[1] for p in body)
            low = max(p[1] for p in part[0]) if letter in "şŞçÇ" else 0
            mid = (left + right) / 2
            if letter in "ğĞ":
                part.append([(mid - 4 + i, top - 5 + 3 * math.sin(math.pi * i / 8)) for i in range(9)])
            elif letter in "üÜöÖ":
                part += [[(mid + d, top - 4), (mid + d + 0.8, top - 3)] for d in (-3, 3)]
            elif letter == "İ":
                part.append([(mid, top - 5), (mid + 0.8, top - 4)])
            elif letter in "şŞçÇ":
                part.append([(mid, low), (mid + 2, low + 3), (mid - 2, low + 5)])
        lines += part
        x += glyph.char_width
    return lines


def fitted(lines):
    """Scaled into the patch, with a point every few units, so that the finger moves evenly."""
    points = [p for line in lines for p in line]
    left, top = min(p[0] for p in points), min(p[1] for p in points)
    wide, high = max(p[0] for p in points) - left, max(p[1] for p in points) - top
    by = min(WIDTH / wide, HEIGHT / high)
    step = max(STEP, sum(math.dist(a, b) for line in lines for a, b in zip(line, line[1:])) * by / MOST * 1.25)
    made = []
    for line in lines:
        flat = []
        line = [((x - left) * by, (y - top) * by) for x, y in line]
        for a, b in zip(line, line[1:]):
            n = max(1, round(math.dist(a, b) / step))
            flat += [round(c, 1) for i in range(n) for c in (a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n)]
        made.append(flat + [round(c, 1) for c in line[-1]])
    return made


data = json.loads(OUT.read_text()) if OUT.exists() else {}
data["studio"] = sys.argv[2]
data["thanks_strokes"] = fitted(strokes_of("Thank you"))
data["studio_strokes"] = fitted(strokes_of(sys.argv[2]))
print(sum(len(s) // 2 for s in data["thanks_strokes"]), sum(len(s) // 2 for s in data["studio_strokes"]), "points")
OUT.write_text(json.dumps(data, ensure_ascii=False, indent=None) + "\n")
