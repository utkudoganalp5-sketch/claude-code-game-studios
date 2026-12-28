"""Builds the close-up heads: cuts them out of MakeHuman's CC0 body, ages them, paints them, dresses
them and writes assets/faces/<who>.glb with one morph per movement the face can make.
Usage: python make_faces.py <makehuman data folder>   (needs numpy, scipy, pillow)"""
import io, json, struct, sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.spatial import cKDTree

DATA = Path(sys.argv[1])
OUT = Path(__file__).resolve().parents[2] / 'assets/faces'
CUT = 4.2      # everything below is out of frame
SIZE = 768
UNITS = 'targets/expression/units/caucasian/'
# name: {target: amount}. The first ones are the mouth's; src/ui/face.gd mixes them.
MORPHS = {
    'open': {'mouth-open': 1}, 'round': {'mouth-pursing': 1, 'mouth-protusion': .5}, 'wide': {'mouth-retraction': 1},
    'press': {'mouth-compression': 1}, 'bite': {'mouth-elevation': .6, 'mouth-part-later': .5}, 'smile': {'mouth-corner-puller': 1},
    'frown': {'mouth-depression': 1}, 'blink': {'eye-left-closure': 1, 'eye-right-closure': 1}, 'stare': {'eye-left-opened-up': 1, 'eye-right-opened-up': 1},
    'brow_up': {'eyebrows-left-up': 1, 'eyebrows-right-up': 1}, 'brow_sad': {'eyebrows-left-inner-up': 1, 'eyebrows-right-inner-up': 1},
    'brow_down': {'eyebrows-left-down': 1, 'eyebrows-right-down': 1},
}
RNG = np.random.default_rng(4)


def target(path):
    moved = np.zeros_like(BASE)
    for line in open(DATA / path):
        p = line.split()
        if len(p) == 4 and p[0] != '#':
            moved[int(p[0])] = [float(x) for x in p[1:]]
    return moved


def read_body():
    v, uv, faces, group = [], [], {}, None
    for line in open(DATA / '3dobjs/base.obj'):
        p = line.split()
        if not p: continue
        if p[0] == 'v': v.append([float(x) for x in p[1:4]])
        elif p[0] == 'vt': uv.append([float(x) for x in p[1:3]])
        elif p[0] == 'g': group = p[1]
        elif p[0] == 'f': faces.setdefault(group, []).append([[int(x) - 1 for x in c.split('/')[:2]] for c in p[1:]])
    return np.array(v), np.array(uv), faces


BASE, UV, FACES = read_body()


def triangles(group, keep=None):
    out = []
    for f in FACES[group]:
        if keep is None or all(keep[c[0]] for c in f):
            for i in range(1, len(f) - 1): out.append([f[0], f[i], f[i + 1]])
    return np.array(out)          # n, 3 corners, (vertex, uv)


def normals(v, tri):
    n = np.zeros_like(v)
    c = np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]])
    for i in range(3): np.add.at(n, tri[:, i], c)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)


def smooth(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Glb:
    def __init__(s): s.bin = b''; s.j = dict(asset={'version': '2.0'}, scene=0, scenes=[{'nodes': []}], nodes=[], meshes=[], accessors=[], bufferViews=[], materials=[], images=[], textures=[], samplers=[{}])

    def view(s, data):
        s.bin += b'\0' * (-len(s.bin) % 4); s.j['bufferViews'].append(dict(buffer=0, byteOffset=len(s.bin), byteLength=len(data))); s.bin += data
        return len(s.j['bufferViews']) - 1

    def acc(s, a, kind, comp=5126):
        a = np.asarray(a, {5126: '<f4', 5125: '<u4'}[comp]); e = dict(bufferView=s.view(a.tobytes()), componentType=comp, count=len(a), type=kind)
        if kind == 'VEC3': e.update(min=a.min(0).tolist(), max=a.max(0).tolist())
        s.j['accessors'].append(e); return len(s.j['accessors']) - 1

    def mesh(s, name, v, tri, color=None, uv=None, image=None, morphs=None, norm=None):
        m = dict(name=name, pbrMetallicRoughness={})
        if image is not None:
            b = io.BytesIO(); image.save(b, 'PNG'); s.j['images'].append(dict(bufferView=s.view(b.getvalue()), mimeType='image/png', name=name))
            s.j['textures'].append(dict(source=len(s.j['images']) - 1, sampler=0)); m['pbrMetallicRoughness'] = dict(baseColorTexture={'index': len(s.j['textures']) - 1})
        s.j['materials'].append(m)
        n = normals(v, tri) if norm is None else norm
        a = dict(POSITION=s.acc(v, 'VEC3'), NORMAL=s.acc(n, 'VEC3'))
        if uv is not None: a['TEXCOORD_0'] = s.acc(uv, 'VEC2')
        if color is not None: a['COLOR_0'] = s.acc(np.broadcast_to(color, (len(v), 3)), 'VEC3')
        p = dict(attributes=a, indices=s.acc(tri.reshape(-1, 1), 'SCALAR', 5125), material=len(s.j['materials']) - 1)
        mesh = dict(name=name, primitives=[p])
        if morphs:
            p['targets'] = [dict(POSITION=s.acc(d, 'VEC3')) for d in morphs.values()]; mesh['extras'] = dict(targetNames=list(morphs)); mesh['weights'] = [0.] * len(morphs)
        s.j['meshes'].append(mesh); s.j['nodes'].append(dict(name=name, mesh=len(s.j['meshes']) - 1)); s.j['scenes'][0]['nodes'].append(len(s.j['nodes']) - 1)

    def save(s, path):
        s.bin += b'\0' * (-len(s.bin) % 4); s.j['buffers'] = [dict(byteLength=len(s.bin))]
        for k in ('images', 'textures'):
            if not s.j[k]: del s.j[k]
        t = json.dumps(s.j).encode(); t += b' ' * (-len(t) % 4)
        path.write_bytes(struct.pack('<III', 0x46546C67, 2, 28 + len(t) + len(s.bin)) + struct.pack('<II', len(t), 0x4E4F534A) + t + struct.pack('<II', len(s.bin), 0x004E4942) + s.bin)


def bake(v, corners, uv):
    """The place on the head of every pixel of its texture."""
    place = np.full((SIZE, SIZE, 3), np.nan)
    for t in corners:
        p = uv[t[:, 1]] * SIZE; q = v[t[:, 0]]
        lo = np.maximum(np.floor(p.min(0)).astype(int) - 1, 0); hi = np.minimum(np.ceil(p.max(0)).astype(int) + 2, SIZE)
        if (hi <= lo).any(): continue
        x, y = np.meshgrid(np.arange(lo[0], hi[0]) + .5, np.arange(lo[1], hi[1]) + .5)
        d = (p[1, 0] - p[0, 0]) * (p[2, 1] - p[0, 1]) - (p[2, 0] - p[0, 0]) * (p[1, 1] - p[0, 1])
        if abs(d) < 1e-9: continue
        a = ((x - p[0, 0]) * (p[2, 1] - p[0, 1]) - (p[2, 0] - p[0, 0]) * (y - p[0, 1])) / d
        b = ((p[1, 0] - p[0, 0]) * (y - p[0, 1]) - (x - p[0, 0]) * (p[1, 1] - p[0, 1])) / d
        ok = (a > -.08) & (b > -.08) & (a + b < 1.08)
        place[y[ok].astype(int), x[ok].astype(int)] = q[0] + a[ok, None] * (q[1] - q[0]) + b[ok, None] * (q[2] - q[0])
    return place


def line_distance(p, points):
    best = np.full(len(p), 9.); along = np.zeros(len(p)); n = len(points) - 1
    for i in range(n):
        a, b = points[i], points[i + 1]; t = np.clip(((p - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
        d = np.linalg.norm(p - a - t[:, None] * (b - a), axis=1); near = d < best
        best[near] = d[near]; along[near] = (i + t[near]) / n
    return best, along


def ring(center, radii, tube, tilt=(0, 0), folds=5, seed=0, n=64, m=16, squash=.8, drop=0.):
    """A roll of cloth round the head or the neck, with folds twisted along it."""
    a, b = np.meshgrid(np.linspace(0, 2 * np.pi, n, endpoint=False), np.linspace(0, 2 * np.pi, m, endpoint=False), indexing='ij')
    r = tube * (1 + .13 * np.sin(folds * b + 3 * a + seed) + .1 * np.sin(2 * a + seed * 2.3) + .05 * np.sin(9 * a - 2 * b + seed))
    out = np.stack([np.sin(a), np.zeros_like(a), np.cos(a)], -1)
    c = out * [radii[0], 0, radii[1]]
    c[..., 1] = c[..., 0] * tilt[0] + c[..., 2] * tilt[1] - drop * np.maximum(0, np.cos(a)) ** 3 + .02 * np.sin(3 * a + seed)
    v = center + c + out * (r * np.cos(b))[..., None] + np.array([0, 1, 0]) * (r * np.sin(b) * squash)[..., None]
    i, j = np.meshgrid(np.arange(n), np.arange(m), indexing='ij'); i2, j2 = (i + 1) % n, (j + 1) % m
    f = lambda x, y: x * m + y
    tri = np.concatenate([np.stack([f(i, j), f(i2, j), f(i2, j2)], -1).reshape(-1, 3), np.stack([f(i, j), f(i2, j2), f(i, j2)], -1).reshape(-1, 3)])
    return v.reshape(-1, 3), tri[:, ::-1]


def beard_field(p, mouth):
    """0 bare skin, 1 full beard."""
    side = np.abs(p[:, 0]); line = mouth[1] - .13 + .62 * smooth(side, .2, .7) - .1 * smooth(side, .5, .75)
    under = smooth(line - p[:, 1], 0, .2) * smooth(p[:, 1], mouth[1] - 1.0, mouth[1] - .7) * smooth(p[:, 2], .42, .8)
    lip = smooth(.075 - np.sqrt((p[:, 1] - mouth[1] - .135 + side * .22) ** 2), 0, .05) * (1 - smooth(side, .26, .36)) * smooth(side, .0, .03) * (p[:, 2] > 1.1)
    return np.maximum(under, .32 * lip)


def join(parts):
    v, t, k = [], [], 0
    for a, b in parts: v.append(a); t.append(b + k); k += len(a)
    return np.concatenate(v), np.concatenate(t)


def shell(v, corners, chosen, push, folds):
    """A second skin over the chosen part, pushed out: cloth over the skull, a beard, a cloak."""
    ids = np.unique(corners[np.isin(corners[..., 0], np.where(chosen)[0]).all(1)][..., 0]); back = np.full(len(v), -1); back[ids] = np.arange(len(ids))
    tri = corners[..., 0]; n = normals(v, tri); tri = back[tri]; tri = tri[(tri >= 0).all(1)]
    p = v[ids]
    return p + n[ids] * (push(p) + folds(p))[:, None], tri


def build(who, mix, look):
    v = BASE.copy()
    for path, amount in mix.items(): v += amount * target('targets/' + path)
    body = triangles('body', BASE[:, 1] > CUT)
    # larger, softer eyes: everything near an eye grows out from its middle, a little flatter inward
    grown = np.zeros(len(v))
    for x in 'lr':
        middle = v[np.unique([c[0] for f in FACES[f'helper-{x}-eye'] for c in f])].mean(0)
        near = np.exp(-(np.linalg.norm((v - middle) * [1, 1.15, .6], axis=1) / .3) ** 4); grown = np.maximum(grown, near)
        v = v + (v - middle) * [1, 1, .55] * (look.get('eyes', .18) * near)[:, None]
    eye = BASE[np.unique([c[0] for f in FACES['helper-l-eye'] for c in f])]; eye_now = v[np.unique([c[0] for f in FACES['helper-l-eye'] for c in f])]
    e0, scale = eye_now.mean(0), np.ptp(eye_now, axis=0).max() / np.ptp(eye, axis=0).max()
    g = Glb()
    # --- skin, painted by place on the head
    uv = UV.copy(); used = uv[np.unique(body[..., 1])]; head = body[(BASE[body[..., 0]][..., 1] > 6.0).all(1)]
    lo = uv[np.unique(head[..., 1])].min(0); hi = uv[np.unique(head[..., 1])].max(0); uv = (uv - lo) / (hi - lo).max()
    place = bake(v, head, uv); ok = ~np.isnan(place[..., 0]); p = place[ok]
    noise = lambda s, k: sum(np.sin(p @ RNG.normal(0, s, 3) + RNG.uniform(0, 6)) for _ in range(k)) / k
    skin = np.array(look['skin']); c = np.tile(skin, (len(p), 1)); side = np.abs(p[:, 0]); q = np.stack([side, p[:, 1], p[:, 2]], 1)
    c *= 1 + .035 * noise(9, 8)[:, None] + .02 * noise(60, 8)[:, None]
    lips = np.unique([x for x in np.where(np.linalg.norm(target(UNITS[0:] + 'mouth-pursing.target'), axis=1) > .035)[0]])
    mouth = v[lips][v[lips][:, 2] > np.quantile(v[lips][:, 2], .5)].mean(0)
    c *= 1 + .05 * smooth(p[:, 1], e0[1] - .1, e0[1] + .4)[:, None] - .1 * (smooth(e0[1] - .5 * scale - p[:, 1], 0, .5) * (p[:, 2] < mouth[2] - .1))[:, None]
    blush = np.exp(-((side - e0[0] * 1.25) ** 2 + (p[:, 1] - (e0[1] * .55 + mouth[1] * .45)) ** 2) / .035) * (p[:, 2] > e0[2] - .2)
    nose = np.exp(-(side ** 2 + (p[:, 1] - (e0[1] * .38 + mouth[1] * .62)) ** 2) / .02) * (p[:, 2] > e0[2])
    c = c * (1 - .2 * (blush + nose)[:, None]) + np.array(look['blush']) * .2 * (blush + nose)[:, None]
    half = .21 * scale * look.get('mouth', 1.)
    lip = smooth(1 - np.sqrt((side / half) ** 2 + ((p[:, 1] - mouth[1] + .01) / (.083 * scale)) ** 2), -.02, .3) * (p[:, 2] > mouth[2] - .22)
    c = c * (1 - .5 * lip[:, None]) + np.array(look['lips']) * .5 * lip[:, None]
    cave = mouth + [0, -.03 * scale, -.3 * scale]; ids = np.unique(body[..., 0]); facing = normals(v, body[..., 0])[ids]
    near = cKDTree(v[ids]).query(p)[1]; inside = (np.einsum('ij,ij->i', facing[near], cave - p) > .02) & (np.linalg.norm((p - cave) * [1, 1.2, .8], axis=1) < .42 * scale) & (p[:, 2] < mouth[2] - .1 * scale) & (p[:, 1] < mouth[1] + .17 * scale)
    c[inside] *= .16
    lid = np.exp(-(((side - e0[0]) / .19) ** 2 + ((p[:, 1] - e0[1]) / .1) ** 2) ** 2 / (scale ** 4) * 1.) * (p[:, 2] > e0[2])
    c *= 1 - look.get('kohl', .45) * lid[:, None]
    k = np.linspace(-1, 1, 9); brow = np.stack([e0[0] + (.03 + .19 * k) * scale, e0[1] + (.235 - .05 * (k - .25) ** 2 - .02 * k) * scale, 0 * k], 1)
    d, t = line_distance(q * [1, 1, 0], brow); wide = look.get('brow', .034) * scale * (1.1 - .75 * t)
    hair = (1 - smooth(d, wide * .45, wide * 1.25)) * (p[:, 2] > e0[2] - .1) * (.93 + .07 * np.sin(p[:, 0] * 160 + p[:, 1] * 90))
    c = c * (1 - .9 * hair[:, None]) + np.array(look['hair']) * .9 * hair[:, None]
    for x, y in look.get('dust', []): pass
    if look.get('freckles'):
        spots = cKDTree(p[RNG.choice(np.where((p[:, 2] > e0[2]) & (side < .55) & (np.abs(p[:, 1] - e0[1] + .17) < .13))[0], 46)]).query(p)[0]
        c *= 1 - .2 * (1 - smooth(spots, .004, .013))[:, None]
    if look.get('beard'):
        k = smooth(beard_field(p, mouth), 0, .25) * (.86 + .14 * np.sin(p[:, 0] * 130 + p[:, 1] * 20)); c = c * (1 - k[:, None]) + np.array(look['beard']) * k[:, None]
    if look.get('lines'):
        c *= 1 - .22 * (smooth(np.sin(p[:, 1] * 62 + 2.5 * np.cos(p[:, 0] * 5)), .72, 1) * (p[:, 1] > e0[1] + .27) * (p[:, 2] > .8))[:, None]
        w, _ = line_distance(q * [1, 1, 0], np.array([[.14, e0[1] - .3, 0], [.25, mouth[1] + .06, 0], [.29, mouth[1] - .08, 0]])); c *= 1 - .4 * np.exp(-(w / .022) ** 2)[:, None] * (p[:, 2] > .9)[:, None]
    img = np.zeros((SIZE, SIZE, 3)); img[ok] = np.clip(c, 0, 1)
    fill = cKDTree(np.argwhere(ok)); empty = np.argwhere(~ok); img[~ok] = img[tuple(np.argwhere(ok)[fill.query(empty)[1]].T)]
    keys, inverse = np.unique(body.reshape(-1, 2), axis=0, return_inverse=True); tri = inverse.reshape(-1, 3)
    n = normals(v, body[..., 0])[keys[:, 0]]
    M = {k: sum(a * target(UNITS + f'{f}.target') for f, a in m.items()) * (1 + look.get('eyes', .18) * grown)[:, None] for k, m in MORPHS.items()}
    look['morphs'] = M
    g.mesh('Skin', v[keys[:, 0]], tri, uv=np.clip(uv[keys[:, 1]], 0, 1), image=Image.fromarray((img * 255).astype('u1')), morphs={k: m[keys[:, 0]] for k, m in M.items()}, norm=n)
    # --- eyes: balls of their own, so they can look round; the shader paints the iris
    a, b = np.meshgrid(np.linspace(0, np.pi, 17), np.linspace(0, 2 * np.pi, 25), indexing='ij')
    ball = np.stack([np.sin(a) * np.cos(b), np.sin(a) * np.sin(b), np.cos(a)], -1).reshape(-1, 3)
    i, j = np.meshgrid(np.arange(16), np.arange(24), indexing='ij'); f = lambda x, y: x * 25 + y
    btri = np.concatenate([np.stack([f(i, j), f(i + 1, j), f(i + 1, j + 1)], -1).reshape(-1, 3), np.stack([f(i, j), f(i + 1, j + 1), f(i, j + 1)], -1).reshape(-1, 3)])
    r = np.ptp(eye_now, axis=0).max() / 2
    for name, s in (('EyeL', 1), ('EyeR', -1)):
        g.mesh(name, ball * r * [1, 1, .96], btri, norm=ball); g.j['nodes'][-1]['translation'] = [float(e0[0] * s), float(e0[1]), float(e0[2])]
    # --- teeth, tongue and lashes move with the face
    for name, groups, color in (('Teeth', ['helper-upper-teeth'], (.30, .26, .23)), ('Tongue', ['helper-tongue'], (.13, .045, .05)),
                                ('Lashes', [f'helper-{s}-eyelashes-{k}' for s in 'lr' for k in (2,)], (.10, .055, .06))):
        tri = np.concatenate([triangles(x)[..., 0] for x in groups]); ids, inv = np.unique(tri, return_inverse=True)
        g.mesh(name, v[ids], inv.reshape(-1, 3), color=color, morphs={k: m[ids] for k, m in M.items()})
    look['dress'](g, v, body, e0, mouth, scale)
    # every head sits with its eyes at the middle of the picture, sized by its own face
    size = look.get('size', 1.) / (e0[1] - mouth[1])
    g.j['nodes'].append(dict(name='Head', scale=[size] * 3, translation=[0, float(-e0[1] * size), float(-e0[2] * size)], children=g.j['scenes'][0]['nodes'])); g.j['scenes'][0]['nodes'] = [len(g.j['nodes']) - 1]
    g.save(OUT / f'{who}.glb'); print(who, len(keys), 'points', (OUT / f'{who}.glb').stat().st_size // 1024, 'KB')


def dome(center, half, rim, tilt, seed, n=72, m=22):
    """Cloth drawn tight over the skull, down to a slanted rim."""
    a, t = np.meshgrid(np.linspace(0, 2 * np.pi, n, endpoint=False), np.linspace(0, 1, m), indexing='ij')
    low = rim + tilt * np.cos(a); start = np.arcsin(np.clip(low / half[1], -.95, .95)); lat = start + (np.pi / 2 - start) * t
    r = 1 + .018 * np.sin(11 * lat + 2.2 * np.sin(2 * a + seed) + 3 * a) + .01 * np.sin(5 * a + seed)
    v = center + np.stack([np.sin(a) * np.cos(lat) * half[0], np.sin(lat) * half[1], np.cos(a) * np.cos(lat) * half[2]], -1) * r[..., None]
    i, j = np.meshgrid(np.arange(n), np.arange(m - 1), indexing='ij'); k = (i + 1) % n; f = lambda x, y: x * m + y
    tri = np.concatenate([np.stack([f(i, j), f(k, j), f(k, j + 1)], -1).reshape(-1, 3), np.stack([f(i, j), f(k, j + 1), f(i, j + 1)], -1).reshape(-1, 3)])
    return v.reshape(-1, 3), tri


def wrap(g, v, body, e0, mouth, scale, color, rolls, grow=1.11):
    skull = v[(v[:, 1] > e0[1] + .3 * scale) & (BASE[:, 1] > 7) & (np.abs(v[:, 0]) < .78 * scale)]
    top = skull[:, 1].max(); mid = np.array([0, e0[1] + .05 * scale, (skull[:, 2].min() + skull[:, 2].max()) / 2 - .02])
    half = np.array([np.abs(skull[:, 0]).max(), top - mid[1], np.ptp(skull[:, 2]) / 2]) * grow
    parts = [dome(mid, half, .1 * scale, .24 * scale, 1)]
    for y, k, tube, tilt, seed in rolls:   # y above the middle of the head; k how far out
        level = np.sqrt(max(0, 1 - (y * scale / half[1]) ** 2))
        parts.append(ring(mid + [0, y * scale, 0], (half[0] * level * k, half[2] * level * k), tube * scale, (tilt[0], tilt[1]), 4, seed, squash=1.05))
    p, t = join(parts); g.mesh('Wrap', p, t, color=color)


def scarf(g, v, body, e0, mouth, scale, color, rolls):
    neck = v[(BASE[:, 1] > 5.9) & (BASE[:, 1] < 6.1) & (np.abs(BASE[:, 0]) < .8)]; c = (neck.min(0) + neck.max(0)) / 2; half = np.ptp(neck, axis=0) / 2
    p, t = join([ring(c + [0, y * scale, .02], (half[0] * k, half[2] * k), tube * scale, tilt, 5, seed, drop=drop * scale) for y, k, tube, tilt, seed, drop in rolls]); g.mesh('Scarf', p, t, color=color)


def locks(g, name, v, body, center, roots, color, seed, wide=.05, morphs=None, near_face=None):
    """Hair as many tapered ribbons. A root is (angle round the head, height, length, sideways drift, how far out)."""
    r = np.random.default_rng(seed); skin = v[np.unique(body[..., 0])]; skin = skin[skin[:, 1] > center[1] - .95]
    around = np.arctan2(skin[:, 0] - center[0], skin[:, 2] - center[2]); far = np.hypot(skin[:, 0] - center[0], skin[:, 2] - center[2])
    look_up = cKDTree(np.stack([around * .8, skin[:, 1]], 1))
    P, T, C, N = [], [], [], []; k = 0; steps = 9
    for angle, high, long, drift, out in roots:
        t = np.linspace(0, 1, steps); a = angle + drift * t ** 1.4 + .05 * np.sin(t * 5 + r.uniform(0, 6)) ; y = high - long * t
        d, idx = look_up.query(np.stack([a * .8, y], 1), 6); reach = np.quantile(far[idx], .8, axis=1); reach = np.convolve(np.pad(reach, 1, 'edge'), [.25, .5, .25], 'valid')
        reach = np.maximum.accumulate(reach[::-1])[::-1] * .35 + reach * .65 + out * (1.1 - .4 * t) + .02
        mid = center * [1, 0, 1] + np.stack([np.sin(a) * reach, y, np.cos(a) * reach], 1)
        way = np.stack([np.cos(a), 0 * a, -np.sin(a)], 1); outward = np.stack([np.sin(a), 0 * a + .15, np.cos(a)], 1); outward /= np.linalg.norm(outward, axis=1, keepdims=True)
        w = wide * r.uniform(.7, 1.3) * np.sin(np.pi * np.clip(.22 + t * .78, 0, 1)) ** .7; w[-1] = .002
        shade = np.array(color) * r.uniform(.7, 1.35)
        for s, lift in ((-1, 0), (0, .35), (1, 0)):
            P.append(mid + way * (w * s)[:, None] + outward * (w * lift)[:, None]); N.append(outward * .8 + way * s * .75); C.append(np.tile(shade, (steps, 1)) * (.75 + .5 * t)[:, None])
        for c in (0, 1):
            for i in range(steps - 1):
                q = k + c * steps + i; T += [[q, q + 1, q + steps], [q + 1, q + steps + 1, q + steps]]
        k += 3 * steps
    P, N = np.concatenate(P), np.concatenate(N); N /= np.linalg.norm(N, axis=1, keepdims=True)
    if morphs: near = cKDTree(v[body[..., 0].ravel()]).query(P)[1]; ids = body[..., 0].ravel()[near]; morphs = {m: d[ids] for m, d in morphs.items()}
    g.mesh(name, P, np.array(T), color=np.concatenate(C), morphs=morphs, norm=N)


def fringe(seed, high, scale, front, sides, count):
    """Roots along the edge of the cloth: short over the brow, long before the ears and at the nape."""
    r = np.random.default_rng(seed); out = []
    for i in range(count):
        a = -np.pi + 2 * np.pi * (i + r.random()) / count; ahead = max(0, np.cos(a)); aside = np.exp(-((abs(a) - 1.35) / .3) ** 2)
        long = (front * ahead ** 2 + sides * aside + .42 * (abs(a) > 1.7)) * r.uniform(.65, 1.2) * scale
        out.append((a, high + (.13 * ahead - .02) * scale + r.uniform(0, .05), max(.12, long), (.32 if a > -.25 else -.32) * ahead * r.uniform(.5, 1.3), r.uniform(.03, .1)))
    return out


def middle(v, e0, scale):
    skull = v[(v[:, 1] > e0[1] + .3 * scale) & (BASE[:, 1] > 7) & (np.abs(v[:, 0]) < .78 * scale)]
    return np.array([0, e0[1], (skull[:, 2].min() + skull[:, 2].max()) / 2 - .02])


def cloak(g, v, body, color, reach=.09):
    p, t = shell(v, body, BASE[:, 1] < 6.2, lambda p: np.full(len(p), reach), lambda p: .025 * np.sin(p[:, 0] * 9 + p[:, 2] * 7)); g.mesh('Cloak', p, t, color=color)


def dress_hero(g, *a):
    v, body, e0, mouth, scale = a
    locks(g, 'Hair', v, body, middle(v, e0, scale), fringe(3, e0[1] + .36 * scale, scale, .36, 1.05, 90), (.085, .055, .06), 3)
    wrap(g, *a, (.24, .15, .24), [(.11, 1.0, .085, (.03, .27), 1), (.22, 1.01, .085, (-.07, .25), 3), (.33, 1.0, .07, (.09, .2), 6)])
    scarf(g, *a, (.04, .27, .29), [(-.16, 1.75, .21, (.06, -.05), 1, .14), (.1, 1.5, .17, (-.07, -.08), 4, .08)]); cloak(g, a[0], a[1], (.17, .11, .17))


def dress_eli(g, *a):
    v, body, e0, mouth, scale = a
    locks(g, 'Hair', v, body, middle(v, e0, scale), fringe(8, e0[1] + .33 * scale, scale, .34, .62, 100), (.19, .11, .07), 8, .056)
    wrap(g, *a, (.34, .21, .18), [(.12, 1.0, .08, (-.04, .27), 2), (.23, 1.0, .07, (.07, .24), 5)])
    scarf(g, *a, (.46, .06, .05), [(-.12, 1.9, .24, (-.06, -.06), 2, .16), (.14, 1.62, .18, (.08, -.09), 5, .1)]); cloak(g, a[0], a[1], (.28, .18, .16))


def dress_merchant(g, *a):
    v, body, e0, mouth, scale = a
    wrap(g, *a, (.4, .22, .08), [(.16, 1.08, .15, (.1, .2), 1), (.3, 1.14, .16, (-.16, .16), 2), (.46, 1.14, .17, (.15, .12), 5), (.62, 1.06, .16, (-.12, .08), 7), (.74, .9, .15, (.08, .04), 9)])
    mid = middle(v, e0, scale); r = np.random.default_rng(6); roots = []
    skin = v[np.unique(body[..., 0])]; field = beard_field(skin, mouth); pick = skin[(field > .3) & (skin[:, 2] > mid[2] - .1)]
    for x, y, z in pick[r.choice(len(pick), 330)]:
        a_ = np.arctan2(x - mid[0], z - mid[2]); lip = y > mouth[1] + .02 and abs(x) < .34
        roots.append((a_, y + .03, (.13 if lip else r.uniform(.26, .5) + .16 * max(0, np.cos(a_ * 1.6))), (np.sign(x) * .16 if lip else -a_ * r.uniform(.1, .3)), .02 if lip else r.uniform(.02, .1)))
    morphs = {k: sum(x * target(UNITS + f'{f}.target') for f, x in m.items()) for k, m in MORPHS.items() if k in ('open', 'round', 'wide', 'smile')}
    locks(g, 'Beard', v, body, mid, roots, (.34, .31, .31), 6, .045, morphs)
    locks(g, 'Hair', v, body, mid, [q for q in fringe(5, e0[1] + .3 * scale, scale, .0, .5, 60) if abs(q[0]) > 1.05], (.3, .27, .27), 5)
    scarf(g, *a, (.33, .16, .24), [(-.2, 1.8, .24, (.04, -.04), 3, .2)]); cloak(g, v, body, (.24, .12, .2), .12)


MAC = 'macrodetails/'
build('hero', {MAC + 'caucasian-female-young.target': .28, MAC + 'caucasian-male-child.target': .36, MAC + 'african-male-young.target': .14, MAC + 'asian-female-young.target': .22, 'head/head-age-decr.target': .3,
               'nose/nose-scale-horiz-decr.target': .35, 'nose/nose-point-up.target': .25, 'chin/chin-width-decr.target': .3, 'head/head-oval.target': .4},
      dict(skin=(.66, .455, .345), blush=(.76, .37, .3), lips=(.62, .31, .28), hair=(.10, .06, .06), brow=.034, kohl=.12, eyes=.24, dress=dress_hero))
build('eli', {MAC + 'caucasian-male-child.target': .46, MAC + 'caucasian-male-young.target': .22, MAC + 'african-male-child.target': .14, MAC + 'asian-male-child.target': .18, 'head/head-oval.target': .3,
              'nose/nose-scale-horiz-decr.target': .3, 'chin/chin-width-decr.target': .15},
      dict(skin=(.70, .49, .37), blush=(.8, .4, .32), lips=(.64, .34, .3), hair=(.17, .10, .07), brow=.03, kohl=.06, eyes=.25, freckles=True, mouth=.95, dress=dress_eli))
build('merchant', {MAC + 'caucasian-male-old.target': .74, MAC + 'african-male-old.target': .26, 'head/head-rectangular.target': .3, 'nose/nose-hump-incr.target': .4},
      dict(skin=(.56, .385, .29), blush=(.6, .3, .24), lips=(.42, .24, .21), hair=(.33, .30, .29), brow=.05, kohl=.22, eyes=.08, lines=True, beard=(.27, .24, .24), dress=dress_merchant))
