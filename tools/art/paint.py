"""Paints the game's scenery. Needs numpy, scipy and Pillow.
  godot -s res://tools/art/dump_props.gd -- <raw dir>     (each WorldProp as a plain silhouette)
  python3 tools/art/paint.py <raw dir>                    (writes assets/art/)
A painted sheet is two pictures, one above the other: the colour, and the masks the shader
lights it with. Red: the edge that catches the light. Green: under 0.35 how polished it is, over
0.4 what glows by itself. Blue and alpha: which way the surface faces, sideways and up."""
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

def facing(height, steep):
    """Which way a relief faces, sideways and up, both 0..1 with 0.5 flat."""
    gy, gx = np.gradient(height); long = np.sqrt((gx * steep) ** 2 + (gy * steep) ** 2 + 1)
    return 0.5 - 0.5 * gx * steep / long, 0.5 + 0.5 * gy * steep / long # up is 1

def masks(rim, polish, glow, relief, steep):
    side, up = facing(relief, steep)
    shine = np.where(glow > 0.02, 0.4 + 0.6 * glow, 0.35 * np.clip(polish, 0, 1))
    coarse = lambda x, n: np.round(x * n) / n # fewer steps make a much smaller file, and look the same lit
    return np.dstack([coarse(rim, 48), coarse(shine, 40), coarse(side, 22), 0.3 + 0.7 * coarse(up, 22)])

def bare(sheet, a):
    """Nothing to store where nothing is seen."""
    return np.where(nd.maximum_filter(a, 5)[..., None] > 0.02, sheet, np.array([0, 0, 0.5, 0.65]))

# ---------------------------------------------------------------- props
KINDS = 'TENT FIRE JAR POST PALM PILLAR BROKEN_PILLAR ARCH GRASS BONES WALL WELL CART ROCK BANNER RIBS STALL SHELF SCALES LANTERN HOUSE RUIN CITY PALACE SCREEN MIRROR COLUMN CHAIR WINDOW'.split()
STONE = {'PILLAR', 'BROKEN_PILLAR', 'ARCH', 'WALL', 'WELL', 'HOUSE', 'RUIN', 'CITY', 'SCREEN', 'ROCK', 'COLUMN', 'CHAIR'}
GLASS = ('PALACE', 'MIRROR', 'WINDOW')
# How polished each stuff is: stone, wood and cloth are dull, glaze, bronze and glass are not.
POLISH = {'JAR': 0.65, 'SCALES': 0.95, 'LANTERN': 0.9, 'BANNER': 0.12, 'TENT': 0.12, 'BONES': 0.45, 'RIBS': 0.45, 'PALACE': 1.0, 'MIRROR': 1.0, 'WINDOW': 0.9, 'COLUMN': 0.75, 'CHAIR': 0.7}
def props(raw):
    index = {}
    for k, name in enumerate(KINDS):
        if name == 'SHELF': continue # its jars move, so it stays drawn
        im = np.asarray(Image.open(raw / f'{k:02d}.png').convert('RGBA'), np.float32) / 255
        big = name in ('CITY', 'PALACE', 'WALL'); f = 1 if big else 2
        ys, xs = np.nonzero(im[..., 3] > 0.01); pad = 10
        y0, y1, x0, x1 = max(0, ys.min() - pad), min(1100, ys.max() + pad), max(0, xs.min() - pad), min(1500, xs.max() + pad)
        im = im[y0:y1, x0:x1]; h, w = im.shape[:2]
        rough = {'LANTERN': 0.5, 'FIRE': 1.2, 'PALACE': 0.5, 'SCALES': 0.7, 'BANNER': 0.8, 'MIRROR': 0.3, 'COLUMN': 0.5, 'CHAIR': 0.4, 'WINDOW': 0.3}.get(name, 1.8 if name in STONE else 1.1)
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
        if name in STONE and name not in ('ROCK', 'COLUMN', 'CHAIR'):
            rows = np.abs(((gy + (noise(h, w, 60 * f, 2) - .5) * 14 * f) / (17 * f)) % 1 - 0.5) * 2
            joint = np.clip((rows - 0.86) * 9, 0, 1) * (noise(h, w, 26 * f, 3) > 0.47)
            body = body * (1 - 0.4 * joint[..., None])
        if name in GLASS: # panes that hold a pale sky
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
        if name in GLASS: halo = np.maximum(halo, pane[..., 0] * 0.6) # glass keeps its own colour through the haze
        colour = np.where(a[..., None] < 0.01, np.array([0.06, 0.04, 0.08]), colour)
        # stains: nothing keeps one colour in the desert
        warm = noise(h, w, 46 * f, 3)[..., None]; colour = np.where(glow[..., None] > 0.1, colour, colour * (0.72 + 0.6 * warm) * (1 + (warm - 0.5) * np.array([0.5, 0.05, -0.4])))
        # relief: the round body, the joints between the stones, then the grain
        round_ = nd.gaussian_filter(a, 7 * f) * 9 * f + nd.gaussian_filter(a, 2.2 * f) * 3 * f
        relief = round_ + (noise(h, w, 16 * f, 3) - .5) * 7 * f * rough + (noise(h, w, 3.2 * f, 2) - .5) * 2.2 * f * rough
        if name in STONE and name not in ('ROCK', 'COLUMN', 'CHAIR'): relief = relief - joint * 2.2 * f
        if name in ('BANNER', 'TENT', 'STALL'): relief = nd.gaussian_filter(a, 6 * f) * 5 * f + noise(h, w, (90 * f, 13 * f), 2) * 9 * f # folds that hang
        polish = POLISH.get(name, 0.3 if name in STONE else 0.22) * (0.55 + 0.9 * noise(h, w, 22 * f, 3))
        save(OUT / f'props/{name.lower()}.png', np.dstack([np.round(colour * 128) / 128, a]), bare(masks(rim, polish, np.clip(glow + halo * (a > 0.02), 0, 1), nd.gaussian_filter(relief, .8), 0.75), a))
        index[name] = [round((x0 - 750) / f, 2), round((y0 - 1050) / f, 2), round(w / f, 2), round(h / f, 2)]
    json.dump(index, open(OUT / 'props/index.json', 'w'))

# ---------------------------------------------------------------- far land
W, H, REPEAT = 2048, 512, 2400.0
K = 2 # pixels to a unit, so the far land stays sharp on a tablet
def ridge(seed, base, wave):
    x = np.linspace(0, 2 * math.pi, W * K, endpoint=False)
    crest = 1 - np.abs(np.sin(x * 1.5 + seed)) * 1.3
    return base - wave * (crest + 0.55 * np.sin(x * 2 + seed * 1.7) + 0.2 * np.sin(x * 7 + seed) + 0.05 * np.sin(x * 23 + seed * 3))

def shapes(kind, line, count, size, seed):
    """Silhouettes standing on the ridge, drawn three times so they wrap."""
    r = np.random.default_rng(seed); im = Image.new('L', (W * 2 * K, H * 2 * K), 0); d = ImageDraw.Draw(im)
    for n in range(count):
        x = (n + 0.2 + 0.6 * r.random()) * W / count; s = size * (0.6 + 0.8 * r.random()); y = float(line[int(x) % W * K]) + s * 0.16
        what = kind[int(r.integers(len(kind)))]
        for off in (-W, 0, W):
            P = lambda *q: [((x + off + a * s) * 2 * K, (y + b * s) * 2 * K) for a, b in q]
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
            if what == 'spire': d.polygon(P((-.2, .2), (-.24, -1.5), (-.05, -2.5), (.17, -1.7), (.22, .2)), 255)
            if what == 'hall': # a row of high arches
                d.rectangle([*P((-1.1, -1.75))[0], *P((1.1, .2))[0]], fill=255); d.rectangle([*P((-1.2, -1.9))[0], *P((1.2, -1.72))[0]], fill=255)
                for c in (-.72, 0, .72):
                    d.pieslice([*P((c - .25, -1.5))[0], *P((c + .25, -.7))[0]], 180, 360, 0); d.rectangle([*P((c - .25, -1.1))[0], *P((c + .25, .4))[0]], fill=0)
            if what == 'mirror':
                d.ellipse([*P((-.3, -1.5))[0], *P((.3, -.3))[0]], fill=255); d.polygon(P((-.07, -.4), (.07, -.4), (.2, .2), (-.2, .2)), 255)
    return np.asarray(im.resize((W * K, H * K), Image.LANCZOS), np.float32) / 255

SETS = {
 'desert': [('mesa peak'.split(), 5, 120), ('mesa column tower'.split(), 6, 62), ('column arch palm'.split(), 7, 80), ('tree palm'.split(), 6, 92)],
 'palace': [('spire spire hall'.split(), 15, 105), ('hall spire hall mirror'.split(), 9, 125), ('hall mirror column'.split(), 7, 145), ('mirror column'.split(), 6, 130)],
 'city': [('tower dome roofs dome tower'.split(), 13, 95), ('dome roofs tower arch'.split(), 11, 110), ('roofs dome arch column'.split(), 9, 130), ('roofs arch tree'.split(), 7, 120)],
}
SHAPE = [(0.0, 46., 1.), (0.0, 58., 4.), (0.0, 66., 7.), (0.0, 60., 11.)]
def land():
    for name, layers in SETS.items():
        for i, (kinds, count, size) in enumerate(layers):
            line = ridge(SHAPE[i][2], 235, SHAPE[i][1] * W / REPEAT * {'desert': 1, 'city': .55, 'palace': .22}[name])
            y = np.arange(H * K, dtype=np.float32)[:, None] / K
            dune = np.clip((y - line[None]) * K + .5, 0, 1); h, w = H * K, W * K
            built = shapes(kinds, line, count, size * W / REPEAT * 1.15, 40 + i) * (1 - dune)
            if i < 3: # worn edges
                gy, gx = np.mgrid[0:h, 0:w].astype(np.float32); built = nd.map_coordinates(built, [gy + (noise(h, w, 9 * K, 3, True) - .5) * 2.6 * K, gx + (noise(h, w, 9 * K, 3, True) - .5) * 2.6 * K], order=1, mode='wrap')
            a = np.clip(dune + built, 0, 1)
            depth = np.clip((y - line[None]) / 270, 0, 1)
            # the edge between the lit and the dark side winds down the face of a dune
            turn = nd.gaussian_filter1d(np.gradient(line) * K, 7 * K, mode='wrap'); gx = np.arange(w)[None].astype(np.float32) / K
            wind = 230 * depth ** 0.75 * (0.6 + 0.4 * np.sin(gx * 2 * math.pi / W * 3 + i)) + 60 * np.sin(depth * 6)
            slope = turn[((gx - wind) * K).astype(int) % w]
            ripple = noise(h, w, (5 * K, 90 * K), 5, True)
            lit = 0.30 + np.clip(0.34 - slope * 0.75, 0, 1) * np.exp(-depth * 5) + (ripple - .5) * 0.28 * np.exp(-depth * 3)
            crest = np.exp(-np.clip(y - line[None], 0, 99) / 2.6) * dune * 0.55
            soft = nd.gaussian_filter(built, 1.0 * K, mode=('nearest', 'wrap'))
            edge = np.clip(soft - np.roll(np.roll(soft, 2 * K, 1), 2 * K, 0), 0, 1) * 0.9
            shade = np.where(dune > .5, lit + crest, 0.17 + edge + (noise(h, w, 12 * K, 4, True) - .5) * .12)
            fog = np.where(dune > .5, np.clip(depth * 1.15, 0, 1) ** .8, np.clip((y - line[None] + 40) / 130, 0, .35))
            save(OUT / f'land/{name}_{i}.png', np.dstack([shade, fog, np.zeros((h, w)), a]))
    # near the eye, dark but sharp
    line = 300 + 26 * np.sin(np.linspace(0, 6 * math.pi, W)) + 14 * np.sin(np.linspace(0, 14 * math.pi, W) + 1)
    r = np.random.default_rng(5); Z = 2 * K; im = Image.new('L', (W * Z, H * Z), 0); d = ImageDraw.Draw(im); big = lambda q: [(a * Z, b * Z) for a, b in q]
    d.polygon(big([(0, H)] + [(x, line[x]) for x in range(W)] + [(W, H)]), 255)
    for n in range(8):
        x = n * W / 8 + r.random() * 150
        for k in range(14):
            lean = (k - 6.5) * 7 + r.random() * 12; tall = 60 + r.random() * 110; foot = line[int(x) % W] + 12
            for off in (-W, 0, W): d.polygon(big([(x + off + k * 5 - 3, foot), (x + off + k * 5 + lean * .35 - 1.6, foot - tall * .55), (x + off + k * 5 + lean, foot - tall), (x + off + k * 5 + lean * .35 + 1.6, foot - tall * .55), (x + off + k * 5 + 3, foot)]), 255)
    a = nd.gaussian_filter(np.asarray(im.resize((W * K, H * K), Image.LANCZOS), np.float32) / 255, 1.0, mode=('nearest', 'wrap'))
    Image.fromarray((np.dstack([np.zeros((H * K, W * K, 3)), a]) * 255).astype(np.uint8)).save(OUT / 'land/near.png')
    # the ground's face: loose sand over packed layers with stones in them, fading into the dark.
    h, w = 384, 1024; y = np.linspace(0, 1, h)[:, None]
    bend = (noise(h, w, (110, 170), 2, True) - .5) * .55
    layer = (y * 6.0 + bend) % 1.0; ledge = np.clip(layer * 5, 0, 1) * np.clip((1 - layer) * 1.6, 0, 1) * np.clip(y * 7 - .5, 0, 1)
    fine = noise(h, w, (4, 22), 4, True); lumps = noise(h, w, 34, 3, True); r = np.random.default_rng(23)
    stones = np.zeros((h, w), np.float32); tone = np.zeros((h, w), np.float32); gy, gx = np.mgrid[0:h, 0:w]
    for n in range(46):
        cx, cy, s = r.random() * w, 26 + r.random() ** 1.5 * (h - 60), 5 + 17 * r.random() ** 2.2
        dx = (gx - cx + w / 2) % w - w / 2; dy = (gy - cy) * 1.5; turn = r.random() * 3; ang = np.arctan2(dy, dx)
        far = np.hypot(dx, dy) / (s * (1 + .17 * np.sin(ang * 3 + turn) + .1 * np.sin(ang * 5 + turn * 2)))
        dome = np.sqrt(np.clip(1 - far ** 2, 0, 1)); tone = np.where(dome > stones, r.random() - .5, tone); stones = np.maximum(stones, dome)
    crack = np.clip(1 - np.abs(noise(h, w, (90, 60), 3, True) - .5) * 34, 0, 1) * np.clip(y * 5 - .8, 0, 1) * (stones < .05)
    relief = lumps * 16 + ledge * 9 + stones * 13 + fine * 4 - crack * 2.5
    v = (0.40 + 0.28 * fine + 0.22 * ledge) * np.exp(-y * 2.5)
    col = v[..., None] * np.array([1.0, 0.62, 0.45]) * (0.75 + 0.5 * lumps[..., None]) * (1 + (noise(h, w, 90, 2, True)[..., None] - .5) * np.array([.35, 0, -.5]))
    rock = (np.exp(-y * 2.2) * (.46 + .28 * tone + .2 * fine))[..., None] * np.array([.86, .68, .66]); on = np.clip(stones * 4, 0, 1)[..., None]
    col = (col * (1 - on) + rock * on) * (1 - .3 * crack[..., None])
    edge = np.clip(y * 60, 0, 1)
    save(OUT / 'land/ground.png', np.dstack([col, (1 - y ** 1.7) * edge * np.ones((h, w))]))
    side, up = facing(relief, .3)
    hollow = np.clip(1 - (nd.gaussian_filter(relief, 9, mode=('nearest', 'wrap')) - relief) / 7, .25, 1) # deep between the stones
    save(OUT / 'land/ground_n.png', np.dstack([side, up, np.clip(.12 + .55 * (stones > .05) * (.5 + tone) + .1 * fine, 0, 1), .3 + .7 * hollow]))
    # noise for the shaders, so they need not compute it for every pixel
    Image.fromarray((np.dstack([noise(256, 256, 16, 3, True)] ) * 255).astype(np.uint8)[..., 0]).save(OUT / 'land/noise.png')

# ---------------------------------------------------------------- what lies about
CELL = 96
def litter():
    """Twelve small things in one row, each standing on the bottom of its cell."""
    big = 4; colours, alphas = [], []; r = np.random.default_rng(9)
    for n in range(12):
        im = Image.new('RGBA', (CELL * big, CELL * big), (0, 0, 0, 0)); d = ImageDraw.Draw(im); s = CELL * big; foot = s * .96
        def stone(cx, half, tall, shade):
            k = [(cx + half * math.cos(a) * (.82 + .3 * r.random()), foot - max(0, tall * math.sin(a) * (.8 + .35 * r.random()))) for a in np.linspace(0, math.pi, 9)]
            d.polygon(k, tuple(int(c * shade) for c in (118, 86, 82)) + (255,))
        def blade(x, lean, tall, wide, c): d.polygon([(x - wide, foot), (x + lean * .4, foot - tall * .6), (x + lean, foot - tall), (x + lean * .4 + wide, foot - tall * .55), (x + wide, foot)], c + (255,))
        if n == 0: stone(s * .5, s * .42, s * .62, 1)
        if n == 1: stone(s * .34, s * .24, s * .34, 1.1); stone(s * .68, s * .2, s * .24, .85)
        if n == 2: [stone(s * (.12 + .15 * k), s * (.05 + .05 * r.random()), s * (.09 + .09 * r.random()), .8 + .4 * r.random()) for k in range(6)]
        if n in (3, 7): [blade(s * (.5 + (k - 8) * .02), (k - 8) * s * .05, s * (.35 + .5 * r.random()) * (1 if n == 3 else .5), s * .011, (112, 90, 48)) for k in range(17)]
        if n == 4:
            for a, b in (((.2, .96), (.55, .5)), ((.55, .5), (.86, .2)), ((.46, .62), (.3, .3)), ((.66, .4), (.62, .1)), ((.36, .75), (.66, .7))): d.line([(a[0] * s, a[1] * s), (b[0] * s, b[1] * s)], (70, 50, 46, 255), int(s * .028))
        if n == 5: d.polygon([(s * .12, foot), (s * .2, s * .62), (s * .46, s * .5), (s * .58, s * .7), (s * .66, foot)], (150, 82, 52, 255)); d.line([(s * .2, s * .72), (s * .54, s * .68)], (205, 160, 104, 255), int(s * .03)); d.polygon([(s * .7, foot), (s * .8, s * .8), (s * .93, foot)], (136, 70, 46, 255))
        if n == 6: d.line([(s * .15, s * .9), (s * .8, s * .8)], (196, 176, 146, 255), int(s * .06)); [d.ellipse([x - s * .055, y - s * .055, x + s * .055, y + s * .055], (206, 186, 156, 255)) for x, y in ((s * .13, s * .86), (s * .15, s * .94), (s * .82, s * .76), (s * .84, s * .84))]
        if n in (8, 11): [d.polygon([(s * (x - w), foot), (s * (x + q), s * (1 - t)), (s * (x + w), foot)], (120 + 30 * k, 165 + 15 * k, 185, 255)) for k, (x, w, q, t) in enumerate(((.3, .1, .05, .55), (.55, .13, -.06, .82 if n == 8 else .4), (.78, .09, .06, .4)))]
        if n == 9: d.polygon([(s * .08, foot), (s * .14, s * .62), (s * .72, s * .5), (s * .82, foot)], (112, 88, 80, 255))
        if n == 10: d.ellipse([s * .2, s * .35, s * .8, s * 1.1], (140, 78, 52, 255)); d.rectangle([0, foot, s, s], fill=(0, 0, 0, 0)); d.ellipse([s * .3, s * .42, s * .5, s * .62], (30, 18, 20, 255))
        px = np.asarray(im.resize((CELL * 2, CELL * 2), Image.LANCZOS), np.float32) / 255; colours.append(px[..., :3]); alphas.append(px[..., 3])
    a = np.concatenate(alphas, 1); c = np.concatenate(colours, 1); h, w = a.shape
    c = c * .62 * (.6 + .8 * noise(h, w, 9, 3)[..., None])
    rim = np.clip(a - shift(a, 3, 3), 0, 1) * .6
    polish = np.concatenate([np.full((h, CELL * 2), k) for k in (.3, .3, .3, .1, .1, .6, .45, .1, 1, .2, .6, 1)], 1)
    soft = nd.gaussian_filter(a, 9) * 34 + noise(h, w, 9, 3) * 7
    save(OUT / 'land/litter.png', np.dstack([c, a]), bare(masks(rim, polish, np.zeros_like(a), soft, .5), a))

if __name__ == '__main__':
    if 'land' not in sys.argv: props(Path(sys.argv[1]))
    land(); litter()
