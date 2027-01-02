"""Pieces the later places share: sand with holes and ledges, worn stone, palms, grass, and the baking of light."""
import sys, os, json
sys.path.insert(0, os.path.dirname(__file__))
from shapes import *
STONE, SANDC, WOOD, ROPE, RED = (lin(h) for h in ('a9805c', 'd9a869', '5d4029', 'a88a5e', 'b8402f'))
SUN = (-.42, .83, .36)   # as in camp.gd, with y away
smooth = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((np.asarray(x, float) - a) / (b - a), 0, 1))


class Place:
    def __init__(s, first, last, gaps=(), shape=None):
        """gaps: [(from x, to x)] ravines across the way. shape(x, y, z) reshapes the sand."""
        s.first, s.last, s.gaps, s.shape = first, last, gaps, shape
        s.parts = {k: Mesh() for k in ('Stone', 'Rocks', 'FarStone', 'Trunk', 'Leaves', 'Grass', 'Wood', 'Rope', 'Goods', 'Fabric', 'Logs')}
        s.solids = []; s.eras = []   # eras: [x0, y0, x1, y1, 1 if it stands only in the memory, 0 if only now]

    def ground(s, x, y):
        x = np.asarray(x, float); y = np.asarray(y, float); o = np.zeros_like(x)
        small = .05 * fbm(np.stack([x * .35, y * .35, o], -1).reshape(-1, 3), 3).reshape(x.shape)
        strip = np.clip((np.abs(y) - .7) / 2.2, 0, 1); back = np.clip((y - 3.2) / 16, 0, 1) ** 1.3
        u = x * .055 + .8 * np.sin(y * .05) + y * .035 + s.last * .13; crest = lambda a: np.sqrt(np.sin(a) ** 2 + .012)
        ridge = np.clip(1 - crest(u * math.pi), 0, 1) ** 1.25 * .9 + .55 * np.clip(1 - crest(u * 1.9 + y * .11 + 1.4), 0, 1) ** 1.4
        z = small * (.25 + strip) + back * (1. + 4.4 * ridge + 1.3 * fbm(np.stack([x * .05, y * .05, o + 3], -1).reshape(-1, 3), 3).reshape(x.shape)) * (1 + np.clip((y - 25) / 45, 0, 1.6))
        z = z - .55 * np.clip((-y - 1.6) / 4, 0, 1) ** 1.4 + .16 * np.clip((-y - 1.5) / 2, 0, 1) * np.sin(x * .7 + 1)
        if s.shape: z = s.shape(x, y, z)
        for a, b in s.gaps:
            wob = .35 * np.sin(y * .9 + a) * np.clip((np.abs(y) - 1.4) / 2, 0, 1); far = smooth(16, 6, y)
            z = z - (z + 6.5) * smooth(a + wob - .05, a + wob + .35, x) * smooth(b + wob + .05, b + wob - .35, x) * far
        return z

    at = lambda s, x, y: float(s.ground(x, y))

    def sand(s):
        w = s.last - s.first; xs = np.r_[np.linspace(s.first - 34, s.first - 3, 24)[:-1], np.linspace(s.first - 3, s.last + 2, int(w * 2.4)), np.linspace(s.last + 2, s.last + 42, 26)[1:]]
        for a, b in s.gaps: xs = np.r_[xs, np.linspace(a - .12, a + .5, 5), np.linspace(b - .5, b + .12, 5)]
        xs = np.unique(np.round(xs, 3)); ys = np.r_[np.linspace(-9, 5, 40), 5 + np.linspace(0, 1, 110)[1:] ** 1.7 * 105]
        X, Y = np.meshgrid(xs, ys, indexing='ij'); m = Mesh().grid(np.stack([X, Y, s.ground(X, Y)], -1), SANDC); m.tinted(.10, .5); o = m.object('Sand')
        if sum(p.normal.z for p in o.data.polygons[:50]) < 0: o.data.flip_normals()
        return o

    def block(s, x, y, z, w, d, h, k=1., turn=0., n=5, bevel=.1, tilt=0., rough=.035, part='Stone'):
        s.parts[part].box((x, y, z), (w, d, h), STONE * k, rough, turn, n, bevel, tilt)

    def terrace(s, x0, x1, top, depth=(-1.3, 2.1), course=.5, solid=True):
        """Courses of worn blocks one can stand on."""
        lays = max(1, round(top / course)); h = top / lays; ys = np.arange(depth[0], depth[1], 1.15)
        for lay in range(lays):
            x = x0
            while x < x1 - .05:
                w = rng.uniform(.85, 1.55); w = x1 - x if x1 - x - w < .6 else w
                for y in ys:
                    if ys[0] < y < ys[-1] and lay < lays - 1: continue   # nobody sees the inside
                    s.block(x + w / 2, y + .57 + rng.uniform(-.05, .05), lay * h + h / 2, w * .985, 1.13, h * .985, rng.uniform(.82, 1.12), rng.uniform(-.015, .015), 4, .09)
                x += w
        if solid: s.solids.append([x0, 0, x1, top])

    def wall(s, x0, x1, y, high, k=(.75, 1.05)):
        for lay in range(int(high / .5)):
            x = x0 + (.25 if lay % 2 else 0) + max(0, lay - 5) * .3; end = x1 - max(0, lay - 4) * .5
            while x < end - .1:
                w = min(rng.uniform(.6, 1.1), end - x + .05); s.block(x + w / 2, y + rng.uniform(-.03, .03), lay * .5 + .2, w * .985, .46, .49, rng.uniform(*k), 0, 3, .1, 0, .03); x += w

    def cliff(s, x, side, deep=5.):
        """The stone lip of a ravine."""
        for lay in range(int(deep / .6)):
            for y in (-1.2, 0., 1.2): s.block(x + side * (.42 + rng.uniform(0, .06) - .05 * lay * 0), y, -.3 - lay * .6 + .02, .9, 1.2, .6, rng.uniform(.7, 1.0), rng.uniform(-.04, .04), 4, .12, 0, .06)

    def rock(s, x, y, r, seed=0, k=1., sink=.35, part='Rocks', flat=.75):
        a, b = (18, 12) if r > .08 else (8, 5)
        s.parts[part].ball((x, y, s.at(x, y) + r * flat * (1 - 2 * sink) * .8), (r, r * .85, r * flat), STONE * k, a, b, None, lambda d, p: p * (1 + .32 * fbm(d * 1.5 + seed, 4) - .12 * np.abs(noise(d * 3.1 + seed)))[:, None])

    def column(s, x, y, hgt, r, z=None, part='Stone'):
        M = s.parts[part]; z = s.at(x, y) - .1 if z is None else z; q = z; M.box((x, y, q + .12), (r * 2.9, r * 2.9, .28), STONE, .02, .1, 4, .1); q += .25
        while q < z + hgt:
            d = rng.uniform(.5, .75) * max(1, r / .5); M.rings([(q + d, 0, 0, r * .955, r * .955), (q + d - .03, 0, 0, r, r), (q + d / 2, 0, 0, r * 1.01, r * 1.01), (q + .03, 0, 0, r, r), (q, 0, 0, r * .955, r * .955)], STONE * rng.uniform(.85, 1.1), 32, None, lambda z_, th: -.035 * np.abs(np.sin(th * 8)))
            v = np.array(M.v[-160:]); v[:, :2] += [x + rng.uniform(-.02, .02), y + rng.uniform(-.02, .02)]; M.v[-160:] = v.tolist(); q += d
        return q

    def pyramid(s, x, y, b, hgt, steps=22):
        for k in range(steps):
            w, w2 = b * (1 - k / steps), b * (1 - (k + .9) / steps); zb, zt = hgt * k / steps, hgt * (k + 1) / steps; a = np.array([[-1, -1], [1, -1], [1, 1], [-1, 1]]) / 2; r = rng.uniform(.985, 1.015)
            rows = np.array([np.c_[a * w * r + [x, y], [zb] * 4], np.c_[a * w * r + [x, y], [zt] * 4], np.c_[a * w2 + [x, y], [zt] * 4]]); s.parts['FarStone'].grid(np.repeat(rows, 1, 0), STONE * rng.uniform(.9, 1.06), wrap=True)

    def arch(s, x, y, w, hgt, d, part='FarStone', z=None):
        z = s.at(x, y) - 1 if z is None else z; M = s.parts[part]
        for sg in (-1, 1): M.box((x + sg * w / 2, y, z + hgt / 2), (w * .28, d, hgt), STONE, .10, 0, 8, .05)
        t = np.linspace(0, math.pi, 12)
        for a, b in zip(t[:-1], t[1:]):
            m = (a + b) / 2; R = w * .5; M.box((x + R * math.cos(m), y, z + hgt + R * math.sin(m)), (R * .55, d, w * .24), STONE * rng.uniform(.9, 1.08), .04, 0, 4, .1, m - math.pi / 2)

    def palm(s, x, y, hgt, bend, seed, sc=1.):
        r = np.random.default_rng(seed); t = np.linspace(0, 1, 44); z0 = s.at(x, y) - .15
        path = np.stack([x + bend * t ** 1.8, y + .15 * np.sin(t * 3 + seed), z0 + hgt * t], 1); s.parts['Trunk'].tube(path, sc * np.interp(t, [0, .06, .2, 1], [.27, .19, .145, .105]) * (1 + .11 * (np.arange(44) % 2)), lin('6f5238'), 10); top = path[-1]
        s.parts['Trunk'].ball(top + [0, 0, .02], (.17 * sc, .17 * sc, .22 * sc), lin('5a4229'), 10, 7); L_ = s.parts['Leaves']
        for k in range(17):
            a = k * 2.4 + r.uniform(-.2, .2); up = np.interp(k, [0, 16], [1.15, -.45]) + r.uniform(-.1, .1); L = sc * r.uniform(1.9, 2.5); q = np.linspace(0, 1, 18); d = np.array([math.cos(a), math.sin(a)])
            mid = top + np.c_[d[0] * q * (1 - .22 * q ** 2) * math.cos(up * .55) * L, d[1] * q * (1 - .22 * q ** 2) * math.cos(up * .55) * L, (up * q - (1.15 + .35 * up) * q ** 2.1) * L * .62 + .08]
            dead = k > 13; c = lin('7a5c34') if dead else lin(['4c5a34', '586338', '3f4f30'][k % 3]); L_.tube(mid, np.linspace(.026, .006, 18) * sc, c * .9, 4); side = np.array([-d[1], d[0], 0]); vv, ff = [], []
            for i in np.arange(1.5, 17.4, .8):
                j = int(i); p0 = mid[j] + (mid[min(j + 1, 17)] - mid[j]) * (i - j); g = mid[min(j + 1, 17)] - mid[max(j - 1, 0)]; g /= np.linalg.norm(g); l = sc * .62 * math.sin(math.pi * (.12 + .86 * i / 17.5)) ** .7 * r.uniform(.85, 1.1)
                for sg in (-1, 1):
                    q1 = p0 + (side * sg * .74 + g * .6) * l + [0, 0, -.33 * l * (1.5 if dead else 1)]; hw = g * .04 * sc; md = p0 * .55 + q1 * .45 + [0, 0, .05 * l]; b = len(vv); vv += [p0 - hw * .6, p0 + hw * .6, md + hw * 1.25, md - hw * 1.25, q1]; ff += [[b, b + 1, b + 2, b + 3], [b + 3, b + 2, b + 4]]
            L_.add(vv, ff, c)

    def tuft(s, x, y, size, k=18):
        z = s.at(x, y)
        for _ in range(k):
            a = rng.uniform(0, 6.283); l = size * rng.uniform(.5, 1.1); o = rng.uniform(0, .35) * l; b = np.array([x + rng.normal(0, .1 * size), y + rng.normal(0, .1 * size), z - .02]); d = np.array([math.cos(a), math.sin(a), 0]); w = np.array([-d[1], d[0], 0]) * .007
            p1, p2 = b + d * o * .4 + [0, 0, l * .6], b + d * o * 1.3 + [0, 0, l]; s.parts['Grass'].add([b - w, b + w, p1 + w * .8, p1 - w * .8, p2], [[0, 1, 2, 3], [3, 2, 4]], lin('b08a4e') * rng.uniform(.7, 1.15))

    def jar(s, x, y, h, c, tilt=0):
        prof = [(0, .02), (.0, .17), (.12, .27), (.35, .33), (.6, .30), (.78, .17), (.86, .12), (.95, .125), (1, .16), (1.0, .13), (.93, .09), (.8, .10)]
        M = Mesh().rings([(z * h, 0, 0, r * h, r * h) for z, r in prof][::-1], lin(c), 20, caps=False)
        for sg in (1, -1): M.tube([(0, sg * .13 * h, .9 * h), (0, sg * .28 * h, .88 * h), (0, sg * .30 * h, .7 * h), (0, sg * .25 * h, .62 * h)], .022 * h, lin(c), 6)
        v = np.array(M.v); ct, st = math.cos(tilt), math.sin(tilt); v = v @ np.array([[ct, 0, -st], [0, 1, 0], [st, 0, ct]]); s.parts['Goods'].add(v + [x, y, s.at(x, y) + (.3 * h if tilt else -.02)], M.f, np.array(M.c))

    def pole(s, x, y, h, r=.045): z = s.at(x, y); s.parts['Wood'].tube([(x, y, z - .2), (x + .01, y, z + h / 2), (x + .03, y, z + h)], [r, r * .9, r * .65], WOOD, 8)

    def sheet(s, x, y, w, d, z, colour, pins, slack=1.05, n=30, m=22, tilt=0., steps=110):
        """A cloth that hangs from pins [(u, v, height)], u and v 0..1."""
        U, V = np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, m), indexing='ij'); p = np.stack([(U - .5) * w, (V - .5) * d, np.full_like(U, z) + V * tilt], -1); pin = np.zeros((n, m), bool)
        for u, v, h in pins: i, j = round(u * (n - 1)), round(v * (m - 1)); pin[i, j] = 1; p[i, j, 2] = h
        q = cloth(p, pin, (n, m), slack, steps, lambda a, b: s.ground(a + x, b + y)); stripe = np.where((np.abs(((V * 6) % 1) - .5) < .14)[..., None], lin(colour) * .55, lin(colour)); s.parts['Fabric'].grid(q + [x, y, 0], stripe.reshape(-1, 3)); return q + [x, y, 0]

    def scatter(s, stones=110, tufts=55, clear=()):
        ok = lambda x, y: not any(a < x < b and y < 3 for a, b in list(clear) + [(a - .4, b + .4) for a, b in s.gaps]) and not any(a < x < b and -1.5 < y < 2.4 for a, _, b, t in s.solids)
        for k in range(stones):
            x, y = rng.uniform(s.first, s.last), rng.choice([rng.uniform(-3.5, -.6), rng.uniform(.8, 7)])
            if ok(x, y): s.rock(x, y, rng.uniform(.02, .07), k, sink=.3)
        for k in range(tufts):
            x, y = rng.uniform(s.first, s.last), rng.choice([rng.uniform(-3.8, -1.3), rng.uniform(1.5, 8)])
            if ok(x, y): s.tuft(x, y, rng.uniform(.18, .42))

    def bake(s, out, name):
        tints = dict(Stone=(.32, 1.4), FarStone=(.2, .5), Rocks=(.3, 3), Trunk=(.35, 5), Leaves=(.35, 3), Wood=(.4, 8), Goods=(.3, 7), Fabric=(.28, 1.8), Logs=(.5, 9), Clay=(.22, 1.1)); o = {}
        for k, m in s.parts.items():
            if m.v:
                like = k[4:] if k[:4] == 'Then' else k[3:] if k[:3] == 'Now' else k
                if like in tints: m.tinted(*tints[like])
                o[k] = m.object(k)
        sand = s.sand(); near = [o[k] for k in ('Stone', 'Clay', 'Rocks', 'Wood', 'Rope', 'Goods', 'Fabric', 'Logs') if k in o] + [o[k] for k in o if k[:4] == 'Then']; tree_ = [o[k] for k in ('Trunk', 'Leaves') if k in o]
        occlude(near + [sand], near + [sand] + tree_[:1], 18, 1.3, .85)
        now = [o[k] for k in o if k[:3] == 'Now']
        if now: occlude(now, now + [sand], 14, 1.3, .85)
        if tree_: occlude(tree_, tree_ + [sand], 10, 1., .6)
        every = list(o.values()) + [sand]; tree, sun = sunlit(every, near + tree_, SUN); x0, wide = s.first - 3, s.last - s.first + 6
        W, H = 1024, 400; px = np.zeros((H, W)); GX, GY = np.meshgrid(np.linspace(x0, x0 + wide, W), np.linspace(-9, 13, H)); GZ = s.ground(GX, GY) + .02
        for jx, jy, jz in ((.2, .3, 0), (.7, .8, .012)):
            d = (sun + Vector((jz, 0, jz * .5))).normalized()
            for r in range(H):
                for c in range(W): px[r, c] += tree.ray_cast(Vector((GX[r, c] + jx * .04, GY[r, c] + jy * .04, GZ[r, c])), d, 40)[3] is None
        px /= 2; k = np.array([1, 2, 1]) / 4
        for ax in (0, 1): px = np.apply_along_axis(lambda m: np.convolve(np.pad(m, 1, 'edge'), k, 'valid'), ax, px)
        img = bpy.data.images.new('shade', W, H); img.colorspace_settings.name = 'Non-Color'; img.pixels.foreach_set(np.repeat(px[:, :, None], 4, 2).astype('f4').ravel()); img.filepath_raw = f'{out}/{name}_shade.png'; img.file_format = 'PNG'; img.save()
        def lit(x):
            top = max([0] + [q[3] for q in s.solids if q[0] <= x <= q[2] and q[1] == 0])
            return round(sum(tree.ray_cast(Vector((x, 0, top + h)), sun, 40)[3] is None for h in (.4, .8, 1.2, 1.5)) / 4, 2)
        json.dump(dict(solids=s.solids, eras=s.eras, gaps=[list(g) for g in list(s.gaps) + getattr(s, 'streets', [])], first=s.first, last=s.last, step=.1, laid=[x0, wide], sun=[lit(x) for x in np.arange(s.first, s.last + .1, .1)]), open(f'{out}/{name}.json', 'w'))
        save(f'{out}/{name}.glb', every); print(name, {q.name: len(q.data.polygons) for q in every}, 'sum', sum(len(q.data.polygons) for q in every))


def far_view(p, seed):
    """Pyramids, arches and pillars on the skyline."""
    r = np.random.default_rng(seed); m = (p.first + p.last) / 2
    p.pyramid(m + r.uniform(-8, 0), 82, 36, 25); p.pyramid(m + 34, 90, 32, 21); p.pyramid(m - 34, 92, 28, 17, 16)
    p.arch(p.first + 9, 25, 4.6, 5.2, 1.6); p.arch(p.last - 9, 26, 4.8, 5.4, 1.5)
    for k in range(4): p.column(m + r.uniform(-16, 16), 24 + r.uniform(0, 3), r.uniform(3.5, 6.5), .75, None, 'FarStone')


def cart(p, cx, cy, colour='6b4a30'):
    """A two-wheeled cart."""
    W = p.parts['Wood']; c = lin(colour); t = np.linspace(0, 2 * math.pi, 25)
    for y in (cy - .62, cy + .62):
        W.tube(np.stack([cx + .48 * np.cos(t), np.full(25, y), .47 + .48 * np.sin(t)], 1), .045, c * .8, 7)
        for a in np.arange(6) * math.pi / 3: W.tube([(cx, y, .47), (cx + .46 * math.cos(a), y, .47 + .46 * math.sin(a))], .02, c, 5)
    W.box((cx, cy, .72), (2.1, 1.05, .08), c, .01, 0, 5, .1); W.tube([(cx + 1.0, cy, .66), (cx + 2.1, cy - .1, .12)], .04, c, 7)
    for y in (cy - .5, cy + .5): W.box((cx, y, .95), (2.1, .05, .30), c * 1.1, .01, 0, 5, .1)


def stall(p, x, y, cloth_colour, w=2.6):
    """A market stall under an awning, its shelf full of jars."""
    for dx, dy, h in ((-w / 2, -.7, 2.1), (w / 2, -.7, 2.15), (-w / 2, .8, 2.6), (w / 2, .8, 2.6)): p.pole(x + dx, y + dy, h)
    p.sheet(x, y + .05, w + .3, 1.6, 2.3, cloth_colour, [(u, .03, 2.1 - .10 * math.sin(math.pi * u)) for u in np.linspace(.03, .97, 6)] + [(u, .97, 2.6 - .06 * math.sin(math.pi * u)) for u in np.linspace(.03, .97, 6)], 1.03, 24, 16, 0., 60)
    W = p.parts['Wood']
    for k, z in enumerate((.72, 1.28)):
        W.box((x, y + .15 + .25 * k, z), (w - .2, .5, .06), WOOD * 1.3, .01, 0, 4, .1)
        for i in range(5):
            h = rng.uniform(.26, .38); v = len(p.parts['Goods'].v); p.jar(x - w / 2 + .35 + i * (w - .7) / 4, y + .1 + .25 * k, h, ('5f8fa8', '7a5c9c', '9c5a38', '5a9a8c')[(i + k) % 4])
            a = np.array(p.parts['Goods'].v); a[v:, 2] += z + .05 - p.at(x, y); p.parts['Goods'].v = a.tolist()
