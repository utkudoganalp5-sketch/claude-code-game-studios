"""The camp and the desert round it. Run: python camp.py <out.glb>"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from shapes import *
bpy.ops.wm.read_factory_settings(use_empty=True)
STONE, SANDC, WOOD, CLOTHC, ROPE, RED = (lin(h) for h in ('a9805c', 'd9a869', '5d4029', '6e5a62', 'a88a5e', 'b8402f'))


def ground(x, y):
    """The sand's height: a walkable strip, dunes behind it, a dip towards the eye."""
    x = np.asarray(x, float); y = np.asarray(y, float); o = np.zeros_like(x)
    small = .05 * fbm(np.stack([x * .35, y * .35, o], -1).reshape(-1, 3), 3).reshape(x.shape)
    strip = np.clip((np.abs(y) - .7) / 2.2, 0, 1)
    back = np.clip((y - 3.2) / 16, 0, 1) ** 1.3
    u = x * .055 + .8 * np.sin(y * .05) + y * .035
    crest = lambda a: np.sqrt(np.sin(a) ** 2 + .012)   # a crest, a little rounded
    ridge = np.clip(1 - crest(u * math.pi), 0, 1) ** 1.25 * .9 + .55 * np.clip(1 - crest(u * 1.9 + y * .11 + 1.4), 0, 1) ** 1.4
    dunes = back * (1.0 + 4.4 * ridge + 1.3 * fbm(np.stack([x * .05, y * .05, o + 3], -1).reshape(-1, 3), 3).reshape(x.shape)) * (1 + np.clip((y - 25) / 45, 0, 1.6))
    front = -.55 * np.clip((-y - 1.6) / 4, 0, 1) ** 1.4 + .16 * np.clip((-y - 1.5) / 2, 0, 1) * np.sin(x * .7 + 1)
    return small * (.25 + strip) + dunes + front


near = []
# sand
xs = np.r_[np.linspace(-46, -13, 24)[:-1], np.linspace(-13, 30, 110), np.linspace(30, 70, 26)[1:]]
ys = np.r_[np.linspace(-9, 5, 40), 5 + np.linspace(0, 1, 120)[1:] ** 1.7 * 105]
X, Y = np.meshgrid(xs, ys, indexing='ij'); sand = Mesh().grid(np.stack([X, Y, ground(X, Y)], -1), SANDC); sand.tinted(.10, .5)
sand_o = sand.object('Sand')
if sand_o.data.polygons[0].normal.z < 0: sand_o.data.flip_normals()

# tent: a sheet over three ridge poles, open to the path
TX, TY = -2.1, 2.7; n, m = 78, 62
U, V = np.meshgrid(np.linspace(-1, 1, n), np.linspace(0, 1, m), indexing='ij')
yy = np.interp(V, [0, .36, 1], [-1.35, 0, 2.15]); zz = np.interp(V, [0, .36, 1], [1.62, 2.55, .04])
xx = U * 2.75; end = np.clip((np.abs(U) - .72) / .28, 0, 1); zz = zz * (1 - end * .97); xx = xx + np.sign(U) * end * .25
p = np.stack([xx, yy, zz], -1); pin = np.zeros((n, m), bool)
iu = lambda u: int(round((u + 1) / 2 * (n - 1))); iv = lambda v: int(round(v * (m - 1)))
for u, h in ((-.68, 2.3), (0, 2.72), (.68, 2.35)): pin[iu(u), iv(.36)] = 1; p[iu(u), iv(.36), 2] = h
for u, h in ((-.68, 1.5), (0, 1.86), (.68, 1.62)): pin[iu(u), 0] = 1; p[iu(u), 0, 2] = h
pin[::11, -1] = 1; pin[0, ::9] = 1; pin[-1, ::9] = 1
q = cloth(p, pin, (n, m), 1.05, 170, lambda x, y: ground(x + TX, y + TY)); q[..., 0] += TX; q[..., 1] += TY
stripe = np.where((np.abs(((V * 9) % 1) - .5) < .13)[..., None], lin('8a5a3c'), CLOTHC); stripe = np.where(((V > .30) & (V < .42))[..., None], lin('5a2f3a'), stripe)
tent = Mesh().grid(q, stripe.reshape(-1, 3)); tent.tinted(.3, 1.6); tent_o = tent.object('Fabric'); near.append(tent_o)
wood = Mesh(); rope = Mesh()
for u, h, v in ((-.68, 2.3, .36), (0, 2.72, .36), (.68, 2.35, .36), (-.68, 1.5, 0), (0, 1.86, 0), (.68, 1.62, 0)):
    a = q[iu(u), iv(v)]; b = np.array([a[0] + .03, a[1] + .02, ground(a[0], a[1]) - .1]); wood.tube([b, (a + b) / 2 + [.015, 0, 0], a + [0, 0, .16]], [.04, .036, .028], WOOD, 9)
for i in list(range(0, n, 11)):
    a = q[i, -1]; e = a + [0, .5, 0]; e[2] = ground(e[0], e[1]); rope.tube([a, e], .008, ROPE, 5); wood.tube([e - [0, .02, .1], e + [0, .05, .14]], .018, WOOD, 6)
for u in (-.68, .68):
    a = q[iu(u), 0]; e = a + [math.copysign(.9, u), -1.0, 0]; e[2] = ground(e[0], e[1]); t = np.linspace(0, 1, 9)[:, None]
    rope.tube(a * (1 - t) + e * t - [0, 0, 1] * (t * (1 - t)) * .25, .009, ROPE, 5); wood.tube([e - [0, 0, .12], e + [math.copysign(.05, u), -.05, .16]], .02, WOOD, 6)
# rug and Eli's empty bed, inside
def sheet(cx, cy, w, d, z, color, turn=0., bumps=(), k=1.02, name='Fabric', nn=40):
    a, b = np.meshgrid(np.linspace(-1, 1, nn), np.linspace(-1, 1, nn), indexing='ij'); c, s_ = math.cos(turn), math.sin(turn)
    x = cx + a * w / 2 * c - b * d / 2 * s_; y = cy + a * w / 2 * s_ + b * d / 2 * c
    fl = lambda x, y: ground(x, y) + sum(h * np.exp(-(((x - bx) / rx) ** 2 + ((y - by) / ry) ** 2) ** 2) for bx, by, rx, ry, h in bumps)
    pp = np.stack([x, y, fl(x, y) + z + .05 * fbm(np.stack([x * 5, y * 5, x * 0], -1).reshape(-1, 3)).reshape(x.shape)], -1)
    r = cloth(pp, np.zeros((nn, nn), bool), (nn, nn), k, 60, fl)
    col = color(a, b) if callable(color) else color
    return Mesh().grid(r, col.reshape(-1, 3) if callable(color) else col)
def rug(a, b):
    c = np.tile(lin('8c2f2a'), (*a.shape, 1)); e = np.maximum(np.abs(a), np.abs(b)); c[e > .78] = lin('d2a35c'); c[e > .88] = lin('2c2346')
    d = (np.abs(((a * 3) % 1) - .5) + np.abs(((b * 2) % 1) - .5)); c[(d < .26) & (e < .74)] = lin('d2a35c'); c[(d < .13) & (e < .74)] = lin('1f7f80'); return c
fab = Mesh()
def join(M, o): M.add(o.v, o.f, np.array(o.c)); return M
join(fab, sheet(-2.1, 2.2, 3.0, 1.9, .03, rug, 0, (), 1.0)); 
join(fab, sheet(-3.1, 2.75, 1.7, .75, .1, lin('6d5a7a'), .05, ((-3.1, 2.75, .75, .3, .14),), 1.04)); 
join(fab, sheet(-2.7, 2.62, .85, .8, .3, lin('1fa7a3'), .3, ((-3.1, 2.75, .75, .3, .17),), 1.10))
fab.ball((-3.85, 2.8, .22), (.16, .27, .10), lin('b79a72'), 20, 12); fab.tinted(.25, 6); near.append(fab.object('Fabric2'))
# goods beside it
goods = Mesh()
def crate(x, y, z, s_, turn):
    goods.box((x, y, ground(x, y) + z + s_ / 2), (s_ * .94,) * 3, WOOD * .55, .004, turn, 3, .03); c, si = math.cos(turn), math.sin(turn)
    for sx in (-1, 1):
        for k in range(4):
            zz_ = ground(x, y) + z + s_ * (.125 + k * .25)
            for dx, dy, w, d in ((sx * s_ / 2, 0, .02, s_), (0, sx * s_ / 2, s_, .02)): goods.box((x + dx * c - dy * si, y + dx * si + dy * c, zz_), (w, d, s_ * .235), WOOD * rng.uniform(.8, 1.25), .006, turn, 3, .1)
        for sy in (-1, 1):
            dx, dy = sx * s_ / 2, sy * s_ / 2; goods.box((x + dx * c - dy * si, y + dx * si + dy * c, ground(x, y) + z + s_ / 2), (.06, .06, s_ * 1.02), WOOD * .8, .004, turn, 3, .1)
crate(1.35, 1.9, 0, .62, .25); crate(1.95, 2.35, 0, .55, -.2); crate(1.45, 1.98, .63, .42, .6)
def jar(x, y, h, c, tilt=0):
    prof = [(0, .02), (.0, .17), (.12, .27), (.35, .33), (.6, .30), (.78, .17), (.86, .12), (.95, .125), (1, .16), (1.0, .13), (.93, .09), (.8, .10)]
    M = Mesh().rings([(z * h, 0, 0, r * h, r * h) for z, r in prof][::-1], c, 26, caps=False)
    for sg in (1, -1): M.tube([(0, sg * .13 * h, .9 * h), (0, sg * .28 * h, .88 * h), (0, sg * .30 * h, .7 * h), (0, sg * .25 * h, .62 * h)], .022 * h, c, 7)
    v = np.array(M.v); ct, st = math.cos(tilt), math.sin(tilt); v = v @ np.array([[ct, 0, -st], [0, 1, 0], [st, 0, ct]]); v += [x, y, ground(x, y) + (.3 * h if tilt else -.02)]
    goods.add(v, M.f, np.array(M.c))
jar(.75, 2.0, .62, lin('9c5a38')); jar(.42, 1.55, .42, lin('b8794a')); jar(2.55, 1.55, .5, lin('8a4a33'), 1.45)
for x, y, r in ((1.0, 2.6, .27), (2.5, 2.6, .24)): goods.ball((x, y, ground(x, y) + r * .85), (r, r * .9, r * 1.1), lin('94794f'), 20, 14, None, lambda d, p: p * (1 + .06 * fbm(d * 4))[:, None]); goods.tube([(x, y, r * 1.9), (x, y, r * 2.3)], [.05, .08], lin('94794f'), 10)
goods.tinted(.3, 7); near.append(goods.object('Goods'))
# the dying fire
FX, FY = 4.6, .95; stones = Mesh(); logs = Mesh()
def rock(M, x, y, r, c=STONE, sink=.35, seed=0, flat=.75):
    a, b = (18, 12) if r > .08 else (10, 7)
    M.ball((x, y, float(ground(x, y)) + r * flat * (1 - 2 * sink) * .8), (r, r * .85, r * flat), c, a, b, None, lambda d, p: p * (1 + .32 * fbm(d * 1.5 + seed, 4) - .12 * np.abs(noise(d * 3.1 + seed)))[:, None])
for k in range(11):
    a = k * 2 * math.pi / 11; rock(stones, FX + .43 * math.cos(a), FY + .40 * math.sin(a), rng.uniform(.09, .13), STONE * .7, .2, k * 5.1)
for k in range(6):
    a = k * math.pi / 3 + .3; logs.tube([(FX + .36 * math.cos(a), FY + .33 * math.sin(a), .05), (FX + .15 * math.cos(a), FY + .15 * math.sin(a), .14), (FX - .05 * math.cos(a), FY - .05 * math.sin(a), .23)], [.045, .042, .03], lin('1c1512'), 9)
logs.tube([(FX + .75, FY + .75, .13), (FX + 1.4, FY + .95, .15), (FX + 2.05, FY + 1.1, .13)], [.15, .16, .14], WOOD, 16); logs.tinted(.5, 9)
wood.tinted(.4, 8)
for x, y, r, s_ in ((7.6, 1.5, .55, 1), (8.35, 1.25, .28, 2), (-5.6, 1.9, .75, 3), (-6.5, 1.35, .33, 4), (10.4, 2.3, .4, 6), (2.6, -2.5, .22, 7), (6.4, -2.9, .34, 8), (11.6, -2.2, .26, 9), (-1.4, -2.7, .3, 10)): rock(stones, x, y, r, seed=s_ * 3.7)
for k in range(130):
    x, y = rng.uniform(-9, 22), rng.choice([rng.uniform(-3.5, -.6), rng.uniform(.8, 7)]); rock(stones, x, y, rng.uniform(.02, .07), seed=k, sink=.3)
# the ruin the path climbs on to: big worn blocks
ruin = Mesh(); h = .56
for lay in range(2):
    x = 13.2 + lay * .0
    while x < 22:
        w = rng.uniform(.9, 1.6)
        for y in (-1.05, .15, 1.35): ruin.box((x + w / 2, y + rng.uniform(-.05, .05), lay * h + h / 2 - .12), (w * .985, 1.18, h * .985), STONE * rng.uniform(.82, 1.12), .035, rng.uniform(-.015, .015), 5, .09)
        x += w
EDGE = x
for k, (x, z, w) in enumerate(((12.75, 0, .9),)): ruin.box((x, .3, .16), (w, 1.7, .5), STONE * .95, .04, .1, 7, .1)
def column(M, x, y, z, hgt, r, broken=True):
    k = 0; zz_ = z; M.box((x, y, zz_ + .12), (r * 2.9, r * 2.9, .28), STONE, .02, .1, 5, .1); zz_ += .25
    while zz_ < z + hgt:
        d = rng.uniform(.5, .75); M.rings([(zz_ + d, 0, 0, r * .955, r * .955), (zz_ + d - .03, 0, 0, r, r), (zz_ + d / 2, 0, 0, r * 1.01, r * 1.01), (zz_ + .03, 0, 0, r, r), (zz_, 0, 0, r * .955, r * .955)], STONE * rng.uniform(.85, 1.1), 40, None, lambda z_, th: -.035 * np.abs(np.sin(th * 9)))
        b = -200; v = np.array(M.v[b:]); v[:, :2] += [x + rng.uniform(-.02, .02), y + rng.uniform(-.02, .02)]; M.v[b:] = v.tolist(); zz_ += d; k += 1
column(ruin, 15.6, 2.7, .3, 3.4, .42); column(ruin, 18.6, 2.8, .3, 4.6, .42); column(ruin, 10.2, 5.2, .3, 1.5, .40)
v0 = len(ruin.v); ruin.box((21, 3, 4.9), (5.4, 1.1, .6), STONE, .05, 0, 9, .08)
# a broken wall that keeps part of the way in the dark, and a slab only a rolling body fits under
for lay in range(8):
    x = 15.9 + (.25 if lay % 2 else 0); end = 19.7 - max(0, lay - 5) * .55
    if lay > 6: x += .7
    while x < end:
        w = min(rng.uniform(.6, 1.1), end - x + .05); ruin.box((x + w / 2, 2.12 + rng.uniform(-.03, .03), lay * .5 + .2), (w * .985, .46, .49), STONE * rng.uniform(.75, 1.05), .03, 0, 4, .1); x += w
GATE = (24.6, 25.5, .82, 2.5)
ruin.box((25.05, .55, 1.23), (.92, 2.7, .82), STONE * .98, .05, .02, 7, .1); ruin.box((25.02, .6, 2.05), (.84, 2.5, .84), STONE * .86, .05, -.04, 7, .1)
ruin.box((25.05, 1.75, .35), (1.0, .8, .95), STONE * .9, .05, .1, 6, .1); ruin.box((25.9, 1.6, .2), (.6, .7, .5), STONE * .9, .05, .5, 5, .12); ruin.box((24.2, 1.9, .15), (.5, .5, .4), STONE, .05, .3, 5, .12)
ruin.tinted(.32, 1.4); ruin_o = ruin.object('Stone'); near.append(ruin_o)
# far ruins, on the dunes
far = Mesh()
def pyramid(x, y, b, hgt, steps=26):
    z0 = 0.
    for k in range(steps):
        f = 1 - k / steps; w = b * f; w2 = b * (1 - (k + .9) / steps) ; zb, zt = z0 + hgt * k / steps, z0 + hgt * (k + 1) / steps; a = np.array([[-1, -1], [1, -1], [1, 1], [-1, 1]]) / 2
        r = rng.uniform(.985, 1.015); rows = np.array([np.c_[a * w * r + [x, y], [zb] * 4], np.c_[a * w * r + [x, y], [zt] * 4], np.c_[a * w2 + [x, y], [zt] * 4]])
        rows = rows + rng.normal(0, .012 * b / steps * 3, rows.shape); far.grid(np.repeat(rows, 1, 0), STONE * rng.uniform(.9, 1.06), wrap=True)
pyramid(13, 78, 40, 27); pyramid(-24, 88, 34, 20, 18); pyramid(43, 95, 30, 21)
def arch(x, y, w, hgt, d, s_=1.):
    z = float(ground(x, y)) - 1
    for sg in (-1, 1): far.box((x + sg * w / 2, y, z + hgt / 2), (w * .28, d, hgt), STONE, .12, 0, 9, .05)
    t = np.linspace(0, math.pi, 13)
    for a, b in zip(t[:-1], t[1:]):
        m_ = (a + b) / 2; R = w * .5; far.box((x + R * math.cos(m_), y, z + hgt + R * math.sin(m_)), (R * .52, d, w * .24), STONE * rng.uniform(.9, 1.08), .04, 0, 4, .1, m_ - math.pi / 2)
arch(-9, 24, 4.6, 5.2, 1.6); arch(24.5, 30, 5.5, 6.5, 1.8)
for x, y, hh in ((3.5, 27, 5.5), (6.2, 28, 3.2), (8.8, 27.5, 6.4), (-15, 30, 5)): column(far, x, y, float(ground(x, y)) - .5, hh, .75)
far.box((30, 40, 5), (3.2, 3.2, 14), STONE, .2, .3, 9, .05); far.tinted(.2, .5); far_o = far.object('FarStone')
# palms
palm_t, palm_l = Mesh(), Mesh()
def palm(x, y, hgt, bend, seed, sc=1.):
    r = np.random.default_rng(seed); t = np.linspace(0, 1, 60); z0 = float(ground(x, y)) - .15
    path = np.stack([x + bend * t ** 1.8, y + .15 * np.sin(t * 3 + seed), z0 + hgt * t], 1); rad = sc * (np.interp(t, [0, .06, .2, 1], [.27, .19, .145, .105]) * (1 + .11 * (np.arange(60) % 2)))
    palm_t.tube(path, rad, lin('6f5238'), 14); top = path[-1]
    palm_t.ball(top + [0, 0, .02], (.17 * sc, .17 * sc, .22 * sc), lin('5a4229'), 14, 10)
    for k in range(19):
        a = k * 2.4 + r.uniform(-.2, .2); up = np.interp(k, [0, 18], [1.15, -.45]) + r.uniform(-.1, .1); L = sc * r.uniform(1.9, 2.5); s_ = np.linspace(0, 1, 24)
        d = np.array([math.cos(a), math.sin(a)]); drop = up * s_ - (1.15 + .35 * up) * s_ ** 2.1; out = s_ * (1 - .22 * s_ ** 2) * math.cos(up * .55)
        mid = top + np.c_[d[0] * out * L, d[1] * out * L, drop * L * .62 + .08]; dead = k > 14; c = lin('7a5c34') if dead else lin(['4c5a34', '586338', '3f4f30'][k % 3])
        palm_l.tube(mid, np.linspace(.026, .006, 24) * sc, c * .9, 5)
        side = np.array([-d[1], d[0], 0]); vv, ff = [], []
        for i in np.arange(2, 23.4, .85):
            j = int(i); p0 = mid[j] + (mid[min(j + 1, 23)] - mid[j]) * (i - j); g = mid[min(j + 1, 23)] - mid[max(j - 1, 0)]; g /= np.linalg.norm(g); l = sc * .62 * math.sin(math.pi * (.12 + .86 * i / 23.5)) ** .7 * r.uniform(.85, 1.1)
            for sg in (-1, 1):
                q1 = p0 + (side * sg * .74 + g * .6) * l + [0, 0, -.33 * l * (1.5 if dead else 1)]; hw = g * .034 * sc; md = (p0 * .55 + q1 * .45) + [0, 0, .05 * l]; b = len(vv)
                vv += [p0 - hw * .6, p0 + hw * .6, md + hw * 1.25, md - hw * 1.25, q1]; ff += [[b, b + 1, b + 2, b + 3], [b + 3, b + 2, b + 4]]
        palm_l.add(vv, ff, c)
palm(-4.9, 3.6, 5.2, .5, 1); palm(9.0, 2.6, 5.9, -.7, 2); palm(10.1, 3.6, 4.4, .8, 3, .9); palm(-9.2, 5.5, 5.0, -.5, 4); palm(24, 4.2, 5.6, -.6, 5); palm(5.6, 8.5, 5.0, .4, 6)
palm_t.tinted(.35, 5); palm_l.tinted(.35, 3); pt, pl = palm_t.object('Trunk'), palm_l.object('Leaves')
# dry grass
grass = Mesh()
def tuft(x, y, s_, k, c=None):
    z = float(ground(x, y))
    for _ in range(k):
        a = rng.uniform(0, 6.283); l = s_ * rng.uniform(.5, 1.1); o = rng.uniform(0, .35) * l; b = np.array([x + rng.normal(0, .05 * s_ * 2), y + rng.normal(0, .05 * s_ * 2), z - .02]); d = np.array([math.cos(a), math.sin(a), 0]); w = np.array([-d[1], d[0], 0]) * .007
        p1, p2 = b + d * o * .4 + [0, 0, l * .6], b + d * o * 1.3 + [0, 0, l]; grass.add([b - w, b + w, p1 + w * .8, p1 - w * .8, p2], [[0, 1, 2, 3], [3, 2, 4]], (c if c is not None else lin('b08a4e')) * rng.uniform(.7, 1.15))
for _ in range(60):
    x = rng.uniform(-9, 24); y = rng.choice([rng.uniform(-3.8, -1.3), rng.uniform(1.5, 8)]); 
    if abs(x - TX) < 3.2 and 1 < y < 5: continue
    if 12.4 < x < 22 and y < 2.3: continue
    tuft(x, y, rng.uniform(.18, .42), 22)
grass_o = grass.object('Grass')
# the camp's far neighbour: guy flag pole
wood.tube([(.62, 3.6, 0), (.6, 3.6, 2), (.64, 3.6, 4.1)], [.045, .04, .03], WOOD, 9)
others = [stones.object('Rocks'), logs.object('Logs'), wood.object('Wood'), rope.object('Rope')]; near += others
occlude(near + [sand_o], near + [sand_o, pt], 28, 1.3, .85); occlude([pt], [pt, pl, sand_o], 24, 1.2, .7); occlude([pl], [pl, pt], 12, .9, .6)
SUN = (-.42, .83, .36)   # as in camp.gd, with y away
solid = near + [pt, pl]
tree, sun = sunlit(near + [sand_o, pt, pl, far_o, grass_o], solid, SUN)
W, H = 1024, 512; px = np.zeros((H, W)); jit = [(.2, .3, 0), (.7, .8, .012), (.4, .9, -.012)]   # the sun's shadows on the sand, from above
gx = np.linspace(-14, 30, W); gy = np.linspace(-9, 13, H); GX, GY = np.meshgrid(gx, gy); GZ = ground(GX, GY) + .02
for jx, jy, jz in jit:
    d = (sun + Vector((jz, 0, jz * .5))).normalized()
    for r in range(H):
        for c in range(W): px[r, c] += tree.ray_cast(Vector((GX[r, c] + jx * .04, GY[r, c] + jy * .04, GZ[r, c])), d, 40)[3] is None
px /= 3; k = np.array([1, 2, 1]) / 4
for ax in (0, 1): px = np.apply_along_axis(lambda m: np.convolve(np.pad(m, 1, 'edge'), k, 'valid'), ax, px)
img = bpy.data.images.new('shade', W, H); img.colorspace_settings.name = 'Non-Color'; img.pixels.foreach_set(np.repeat(px[:, :, None], 4, 2).astype('f4').ravel()); img.filepath_raw = sys.argv[1].replace('camp.glb', 'camp_shade.png'); img.file_format = 'PNG'; img.save()
import json
solids = [[12.3, 0, 13.25, .41], [13.2, 0, round(EDGE, 2), 1.0], [GATE[0], GATE[2], GATE[1], GATE[3]]]   # x, from, x, to
def lit(x):
    top = max([0] + [s[3] for s in solids[:2] if s[0] <= x <= s[2]])
    return round(sum(tree.ray_cast(Vector((x, 0, top + h)), sun, 40)[3] is None for h in (.4, .8, 1.2, 1.5)) / 4, 2)
json.dump(dict(solids=solids, first=-12., step=.1, sun=[lit(x) for x in np.arange(-12, 30, .1)]), open(sys.argv[1].replace('camp.glb', 'camp.json'), 'w'))
everything = near + [sand_o, far_o, pt, pl, grass_o]; save(sys.argv[1], everything)
print({o.name: len(o.data.polygons) for o in everything}); print('path', [round(float(ground(x, 0.)), 3) for x in range(-6, 14, 2)])
