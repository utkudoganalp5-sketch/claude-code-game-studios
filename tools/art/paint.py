"""Paints the game's scenery. Needs numpy, scipy and Pillow.
  godot -s res://tools/art/dump_props.gd -- <raw dir>     (each WorldProp as a plain silhouette)
  python3 tools/art/paint.py <raw dir>                    (writes assets/art/)
A painted sheet is two pictures, one above the other: the colour, and the masks the shader
lights it with (red: edge that catches the light, green: what glows by itself)."""
import sys, json, math
from pathlib import Path
import numpy as np
from scipy import ndimage as nd
from PIL import Image, ImageDraw

OUT = Path('assets/art')
rng = np.random.default_rng(11)

def noise(h, w, cell, octaves=4, wrap=False):
    """Soft value noise, 0..1. With wrap it repeats sideways."""
    total = np.zeros((h, w), np.float32); weight = 0
    cy, cx = cell if isinstance(cell, tuple) else (cell, cell)
    for o in range(octaves):
        gy, gx = max(2, int(h / cy) + 2), max(2, round(w / cx))
        grid = rng.random((gy + 1, gx + (0 if wrap else 1))).astype(np.float32)
        if wrap: grid = np.concatenate([grid, grid[:, :1]], 1)
        y = np.linspace(0, gy - 1e-3, h); x = np.linspace(0, gx - 1e-3, w)
        yi, xi = y.astype(int), x.astype(int); fy, fx = y - yi, x - xi
        fy, fx = (f * f * (3 - 2 * f) for f in (fy, fx)); fy = fy[:, None]
        a = grid[yi][:, xi] * (1 - fx) + grid[yi][:, xi + 1] * fx
        b = grid[yi + 1][:, xi] * (1 - fx) + grid[yi + 1][:, xi + 1] * fx
        k = 0.5 ** o; total += (a * (1 - fy) + b * fy) * k; weight += k
        cy, cx = max(1.5, cy / 2), max(1.5, cx / 2)
    return total / weight

def shift(a, dx, dy): return nd.shift(a, (dy, dx), order=1, mode='nearest')

def save(path, *layers):
    im = np.concatenate([np.clip(l, 0, 1) for l in layers], 0)
    Image.fromarray((im * 255 + 0.5).astype(np.uint8)).save(path)

# ---------------------------------------------------------------- props
KINDS = 'TENT FIRE JAR POST PALM PILLAR BROKEN_PILLAR ARCH GRASS BONES WALL WELL CART ROCK BANNER RIBS STALL SHELF SCALES LANTERN HOUSE RUIN CITY PALACE SCREEN'.split()
STONE = {'PILLAR', 'BROKEN_PILLAR', 'ARCH', 'WALL', 'WELL', 'HOUSE', 'RUIN', 'CITY', 'SCREEN', 'ROCK'}
def props(raw):
    index = {}
    for k, name in enumerate(KINDS):
        if name == 'SHELF': continue # its jars move, so it stays drawn
        im = np.asarray(Image.open(raw / f'{k:02d}.png').convert('RGBA'), np.float32) / 255
        big = name in ('CITY', 'PALACE', 'WALL'); f = 1 if big else 2
        ys, xs = np.nonzero(im[..., 3] > 0.01); pad = 10
        y0, y1, x0, x1 = max(0, ys.min() - pad), min(1100, ys.max() + pad), max(0, xs.min() - pad), min(1500, xs.max() + pad)
        im = im[y0:y1, x0:x1]; h, w = im.shape[:2]
        rough = {'LANTERN': 0.5, 'FIRE': 1.2, 'PALACE': 0.5, 'SCALES': 0.7, 'BANNER': 0.8}.get(name, 1.8 if name in STONE else 1.1)
        gy, gx = np.mgrid[0:h, 0:w].astype(np.float32)
        wx, wy = ((noise(h, w, 9 * f, 3) - 0.5) * 5 * rough * f / 2 for _ in 'xy')
        im = np.stack([nd.map_coordinates(im[..., c], [gy + wy, gx + wx], order=1, mode='constant') for c in range(4)], -1)
        a = im[..., 3]; rgb = im[..., :3]
        if name in STONE: # chips and cracks out of the edge
            near = nd.gaussian_filter(a, 5 * f / 2)
            a = a * np.clip((near + noise(h, w, 14 * f, 4) * 0.75 - 0.62) * 9, 0, 1)
        light = rgb.max(-1); glow = np.clip((light - 0.62) * 4, 0, 1) * a
        dyed = np.clip((rgb.max(-1) - rgb.min(-1) - 0.12) * 5, 0, 1) * (1 - glow)
        # inside: worn plaster or wood, lighter up where the sky reaches
        grain = noise(h, w, (10 * f, 34 * f) if name in STONE else (40 * f, 7 * f), 5)
        up = 1 - np.linspace(0, 1, h)[:, None]
        body = np.array([0.105, 0.075, 0.125]) * (0.62 + 0.75 * (grain[..., None] - 0.5) * 2 * 0.8 + 0.5 * up[..., None])
        if name in STONE and name != 'ROCK':
            rows = np.abs(((gy + (noise(h, w, 60 * f, 2) - .5) * 14 * f) / (17 * f)) % 1 - 0.5) * 2
            joint = np.clip((rows - 0.86) * 9, 0, 1) * (noise(h, w, 26 * f, 3) > 0.47)
            body = body * (1 - 0.4 * joint[..., None])
        if name == 'PALACE': # panes that hold a pale sky
            pane = np.clip((rgb[..., 2] - 0.2) * 3, 0, 1)[..., None]
            sky = 0.2 + 0.7 * np.clip(np.sin(gy / 120 + gx / 70 + noise(h, w, (260, 60), 2) * 4), 0, 1) ** 2 + 0.12 * up
            body = body * np.array([0.9, 1.2, 1.5]) * (1 - pane) + pane * sky[..., None] * np.array([0.66, 0.92, 1.0]); dyed = dyed * 0
        cloth = rgb * (0.72 + 0.55 * (noise(h, w, (60 * f, 9 * f), 3)[..., None] - 0.35))
        colour = body * (1 - dyed[..., None]) + cloth * dyed[..., None]
        colour = colour * (1 - glow[..., None]) + rgb * glow[..., None]
        # rim: the edge turned to the light, broken by the grain
        rim = np.zeros_like(a)
        for d, k in ((1.6, 0.9), (4.0, 0.45), (9.0, 0.2)):
            soft = nd.gaussian_filter(a, d * f / 4)
            rim += k * np.clip(soft - shift(soft, d * f / 2, d * f / 2.4), 0, 1)
        rim = np.clip(rim * 1.25 * (0.45 + 0.9 * noise(h, w, 8 * f, 3)), 0, 1) * a * (1 - glow)
        halo = nd.gaussian_filter(glow, 9 * f) * 0.5
        if name == 'PALACE': halo = np.maximum(halo, pane[..., 0] * 0.6) # glass keeps its own colour through the haze
        colour = np.where(a[..., None] < 0.01, np.array([0.06, 0.04, 0.08]), colour)
        save(OUT / f'props/{name.lower()}.png', np.dstack([colour, a]), np.dstack([rim, np.clip(glow + halo * (a > 0.02), 0, 1), np.zeros_like(a), np.ones_like(a)]))
        index[name] = [round((x0 - 750) / f, 2), round((y0 - 1050) / f, 2), round(w / f, 2), round(h / f, 2)]
    json.dump(index, open(OUT / 'props/index.json', 'w'))

# ---------------------------------------------------------------- far land
W, H, REPEAT = 2048, 512, 2400.0
def ridge(seed, base, wave):
    x = np.linspace(0, 2 * math.pi, W, endpoint=False)
    crest = 1 - np.abs(np.sin(x * 1.5 + seed)) * 1.3
    return base - wave * (crest + 0.55 * np.sin(x * 2 + seed * 1.7) + 0.2 * np.sin(x * 7 + seed) + 0.05 * np.sin(x * 23 + seed * 3))

def shapes(kind, line, count, size, seed):
    """Silhouettes standing on the ridge, drawn three times so they wrap."""
    r = np.random.default_rng(seed); im = Image.new('L', (W * 2, H * 2), 0); d = ImageDraw.Draw(im)
    for n in range(count):
        x = (n + 0.2 + 0.6 * r.random()) * W / count; s = size * (0.6 + 0.8 * r.random()); y = float(line[int(x) % W]) + s * 0.16
        what = kind[int(r.integers(len(kind)))]
        for off in (-W, 0, W):
            P = lambda *q: [((x + off + a * s) * 2, (y + b * s) * 2) for a, b in q]
            if what == 'mesa': d.polygon(P((-1.5, .2), (-1.0, -.62), (-.78, -.9), (.5, -.94), (.74, -.6), (1.4, .2)), 255)
            if what == 'peak': d.polygon(P((-1.6, .2), (-.5, -.8), (-.1, -1.25), (.2, -.95), (.9, -.3), (1.7, .2)), 255)
            if what == 'column':
                for k in range(3):
                    top = -1.0 - .5 * ((n * 7 + k * 5) % 4) / 3; c = -.6 + k * .55
                    d.polygon(P((c - .09, .2), (c - .07, top), (c + .02, top - .07), (c + .08, top + .04), (c + .1, .2)), 255)
                    if k < 2 and n % 2: d.polygon(P((c - .14, top - .02), (c + .62, top - .16), (c + .62, top - .03), (c - .14, top + .11)), 255)
            if what == 'tower':
                d.polygon(P((-.26, .2), (-.2, -1.5), (.2, -1.5), (.26, .2)), 255); d.polygon(P((-.27, -1.5), (-.2, -1.72), (0, -2.0), (.2, -1.72), (.27, -1.5)), 255)
            if what == 'dome':
                d.polygon(P((-.72, .2), (-.72, -.5), (.72, -.5), (.72, .2)), 255)
                d.pieslice([*P((-.55, -1.05))[0], *P((.55, .1))[0]], 180, 360, 255); d.line(P((0, -1.0), (0, -1.3)), 255, max(2, int(s * .07)))
            if what == 'roofs':
                for a, b, t in ((-.95, -.35, -.62), (-.4, .3, -.95), (.22, .95, -.5)): d.polygon(P((a, .2), (a, t), (b, t), (b, .2)), 255)
            if what == 'arch':
                d.polygon(P((-.6, .2), (-.6, -1.2), (.6, -1.2), (.6, .2)), 255); d.pieslice([*P((-.36, -.95))[0], *P((.36, -.1))[0]], 180, 360, 0); d.rectangle([*P((-.36, -.53))[0], *P((.36, .3))[0]], fill=0)
            if what == 'palm':
                d.line(P((0, .2), (.08, -.5), (.02, -1.1)), 255, max(2, int(s * .11)))
                for k in range(7):
                    t = math.pi * (1.0 + k / 6); d.line(P((.02, -1.1), (.02 + .36 * math.cos(t), -1.22 + .2 * math.sin(t)), (.02 + .62 * math.cos(t), -.98 + .16 * math.sin(t))), 255, max(2, int(s * .07)))
            if what == 'tree':
                d.line(P((0, .2), (.05, -.45), (-.05, -.95)), 255, max(2, int(s * .1)))
                for a, b, c, e in ((.03, -.4, .45, -.8), (0, -.6, -.42, -.95), (-.02, -.8, .22, -1.25), (.3, -.65, .5, -1.0), (-.25, -.8, -.5, -1.2)): d.line(P((a, b), (c, e)), 255, max(1, int(s * .045)))
    return np.asarray(im.resize((W, H), Image.LANCZOS), np.float32) / 255

SETS = {
 'desert': [('mesa peak'.split(), 5, 120), ('mesa column tower'.split(), 6, 62), ('column arch palm'.split(), 7, 80), ('tree palm'.split(), 6, 92)],
 'city': [('tower dome roofs dome tower'.split(), 13, 95), ('dome roofs tower arch'.split(), 11, 110), ('roofs dome arch column'.split(), 9, 130), ('roofs arch tree'.split(), 7, 120)],
}
SHAPE = [(0.0, 46., 1.), (0.0, 58., 4.), (0.0, 66., 7.), (0.0, 60., 11.)]
def land():
    for name, layers in SETS.items():
        for i, (kinds, count, size) in enumerate(layers):
            line = ridge(SHAPE[i][2], 235, SHAPE[i][1] * W / REPEAT * (1 if name == 'desert' else .55))
            y = np.arange(H, dtype=np.float32)[:, None]
            dune = np.clip(y - line[None] + .5, 0, 1)
            built = shapes(kinds, line, count, size * W / REPEAT * 1.15, 40 + i) * (1 - dune)
            if i < 3: # worn edges
                gy, gx = np.mgrid[0:H, 0:W].astype(np.float32); built = nd.map_coordinates(built, [gy + (noise(H, W, 7, 2, True) - .5) * 4, gx + (noise(H, W, 7, 2, True) - .5) * 4], order=1, mode='wrap')
            a = np.clip(dune + built, 0, 1)
            depth = np.clip((y - line[None]) / 270, 0, 1)
            # the edge between the lit and the dark side winds down the face of a dune
            turn = nd.gaussian_filter1d(np.gradient(line), 7, mode='wrap'); gx = np.arange(W)[None].astype(np.float32)
            wind = 230 * depth ** 0.75 * (0.6 + 0.4 * np.sin(gx * 2 * math.pi / W * 3 + i)) + 60 * np.sin(depth * 6)
            slope = turn[((gx - wind).astype(int)) % W]
            ripple = noise(H, W, (5, 90), 4, True)
            lit = 0.30 + np.clip(0.34 - slope * 0.75, 0, 1) * np.exp(-depth * 5) + (ripple - .5) * 0.28 * np.exp(-depth * 3)
            crest = np.exp(-np.clip(y - line[None], 0, 99) / 2.6) * dune * 0.55
            soft = nd.gaussian_filter(built, 1.2, mode=('nearest', 'wrap'))
            edge = np.clip(soft - np.roll(np.roll(soft, 2, 1), 2, 0), 0, 1) * 0.9
            shade = np.where(dune > .5, lit + crest, 0.17 + edge + (noise(H, W, 12, 3, True) - .5) * .1)
            fog = np.where(dune > .5, np.clip(depth * 1.15, 0, 1) ** .8, np.clip((y - line[None] + 40) / 130, 0, .35))
            save(OUT / f'land/{name}_{i}.png', np.dstack([shade, fog, np.zeros((H, W)), a]))
    # near the eye, out of focus
    line = 300 + 26 * np.sin(np.linspace(0, 6 * math.pi, W)) + 14 * np.sin(np.linspace(0, 14 * math.pi, W) + 1)
    r = np.random.default_rng(5); im = Image.new('L', (W, H), 0); d = ImageDraw.Draw(im)
    d.polygon([(0, H)] + [(x, line[x]) for x in range(W)] + [(W, H)], 255)
    for n in range(8):
        x = n * W / 8 + r.random() * 150
        for k in range(14):
            lean = (k - 6.5) * 7 + r.random() * 12; tall = 60 + r.random() * 110; foot = line[int(x) % W] + 12
            for off in (-W, 0, W): d.polygon([(x + off + k * 5 - 5, foot), (x + off + k * 5 + lean, foot - tall), (x + off + k * 5 + 5, foot)], 255)
    a = nd.gaussian_filter(np.asarray(im, np.float32) / 255, 6.5, mode=('nearest', 'wrap'))
    Image.fromarray((np.dstack([np.zeros((H, W, 3)), a]) * 255).astype(np.uint8)).save(OUT / 'land/near.png')
    # the ground's face: sand over packed layers, fading into the dark. Repeats sideways.
    h, w = 256, 1024; y = np.linspace(0, 1, h)[:, None]
    bend = (noise(h, w, (90, 170), 2, True) - .5) * .5
    strata = 0.5 + 0.5 * np.sin((y * 5.5 + bend) * 2 * math.pi)
    g = noise(h, w, (4, 26), 4, True); pebble = np.clip((noise(h, w, 9, 2, True) - .74) * 7, 0, 1)
    v = (0.42 + 0.34 * g + 0.16 * strata) * np.exp(-y * 3.1) + pebble * .28 * np.exp(-y * 2)
    col = v[..., None] * np.array([1.0, 0.60, 0.44]); edge = np.clip(y * 40, 0, 1)
    save(OUT / 'land/ground.png', np.dstack([col, (1 - y ** 1.5) * edge * np.ones((h, w))]))
    # noise for the shaders, so they need not compute it for every pixel
    Image.fromarray((np.dstack([noise(256, 256, 16, 3, True)] ) * 255).astype(np.uint8)[..., 0]).save(OUT / 'land/noise.png')

if __name__ == '__main__':
    props(Path(sys.argv[1])); land()
