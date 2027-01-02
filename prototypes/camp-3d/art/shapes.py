"""Mesh helpers: lofts, noise, a small cloth solver and vertex occlusion. x right, y away, z up."""
import bpy, math
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

rng = np.random.default_rng(7)


def lin(h):
    c = np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
    return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)


_perm = rng.random((64, 64, 64))


def noise(p):
    """Smooth value noise, -1..1, of an (n,3) array."""
    p = np.asarray(p, float); i = np.floor(p).astype(int); f = p - i; f = f * f * (3 - 2 * f)
    out = np.zeros(len(p))
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1]) * (f[:, 2] if dz else 1 - f[:, 2])
                out += w * _perm[(i[:, 0] + dx) % 64, (i[:, 1] + dy) % 64, (i[:, 2] + dz) % 64]
    return out * 2 - 1


def fbm(p, n=4):
    p = np.asarray(p, float); return sum(noise(p * 2 ** k + 9.1 * k) / 2 ** k for k in range(n)) / 1.9


class Mesh:
    def __init__(s): s.v = []; s.f = []; s.c = []; s.w = []

    def add(s, v, f, color, weight=None):
        b = len(s.v); v = np.asarray(v, float)
        o = v - v.mean(0); vol = sum(np.dot(o[q[0]], np.cross(o[q[i]], o[q[i + 1]])) for q in f for i in range(1, len(q) - 1))
        if vol < 0: f = [q[::-1] for q in f]   # faces look outward
        s.v += v.tolist(); s.f += [[b + i for i in q] for q in f]
        c = np.asarray(color, float); s.c += (np.tile(c, (len(v), 1)) if c.ndim == 1 else c).tolist()
        s.w += [weight(p) if weight else {} for p in v]
        return s

    def grid(s, pts, color, weight=None, wrap=False, caps=False):
        """pts: (rings, around, 3)."""
        n, m = pts.shape[:2]; f = []
        for i in range(n - 1):
            for j in range(m if wrap else m - 1):
                k = (j + 1) % m
                f.append([i * m + j, i * m + k, (i + 1) * m + k, (i + 1) * m + j])
        if caps: f += [list(range(m))[::-1], [(n - 1) * m + j for j in range(m)]]
        return s.add(pts.reshape(-1, 3), f, color, weight)

    def tube(s, path, r, color, n=10, weight=None, flat=1.0):
        """A tube along a path; r per point."""
        path = np.asarray(path, float); r = np.broadcast_to(r, len(path)); t = np.gradient(path, axis=0)
        t /= np.linalg.norm(t, axis=1)[:, None]; up = np.array([0, 1., 0]) if abs(t[0][1]) < .9 else np.array([1., 0, 0])
        rows = []
        for p, d, q in zip(path, t, r):
            a = np.cross(up, d); a = a / np.linalg.norm(a) if np.linalg.norm(a) > 1e-3 or not rows else side; side = a; b = np.cross(d, a)
            th = np.arange(n) * 2 * math.pi / n
            rows.append(p + q * (np.cos(th)[:, None] * a + flat * np.sin(th)[:, None] * b))
        return s.grid(np.array(rows), color, weight, wrap=True, caps=True)

    def rings(s, rows, color, n=24, weight=None, folds=None, caps=True):
        """Level rings: (z, cx, cy, rx, ry) from the top down."""
        th = np.arange(n) * 2 * math.pi / n; out = []
        for z, cx, cy, rx, ry in rows:
            k = 1 + (folds(z, th) if folds else 0)
            out.append(np.stack([cx + rx * np.cos(th) * k, cy + ry * np.sin(th) * k, np.full(n, z)], 1))
        return s.grid(np.array(out)[:, ::-1], color, weight, wrap=True, caps=caps)

    def ball(s, c, r, color, n=18, m=12, weight=None, shape=None):
        r = np.broadcast_to(r, 3); rows = []
        for i in range(m + 1):
            a = math.pi * i / m; th = np.arange(n) * -2 * math.pi / n
            rows.append(np.stack([math.sin(a) * np.cos(th), math.sin(a) * np.sin(th), np.full(n, math.cos(a))], 1))
        d = np.array(rows)
        p = d * r
        if shape: p = shape(d.reshape(-1, 3), p.reshape(-1, 3)).reshape(p.shape)
        return s.grid(p + np.asarray(c), color, weight, wrap=True)

    def box(s, c, size, color, rough=.0, turn=0., n=6, bevel=.12, tilt=0.):
        """A worn stone block or a crate: a cube of n x n faces, rounded and beaten."""
        g = np.linspace(-1, 1, n + 1); whole = Mesh()   # all six sides go in together: one flat side alone has no outside
        for ax in range(3):
            for sg in (-1, 1):
                a, b = np.meshgrid(g, g, indexing='ij'); p = np.zeros((n + 1, n + 1, 3))
                p[..., ax] = sg; p[..., (ax + 1) % 3] = a * sg; p[..., (ax + 2) % 3] = b
                q = p.reshape(-1, 3); r = np.abs(q); over = np.clip(r - (1 - bevel), 0, 1)
                q = np.sign(q) * (np.minimum(r, 1 - bevel) + over * .45)
                q = q * np.asarray(size) / 2
                if rough: q = q + rough * np.stack([fbm(q * 2.1 + np.asarray(c) * 3 + 7 * k, 4) for k in range(3)], 1)
                ca, sa, ct, st = math.cos(turn), math.sin(turn), math.cos(tilt), math.sin(tilt)
                q = q @ np.array([[ct, 0, st], [0, 1, 0], [-st, 0, ct]]) @ np.array([[ca, sa, 0], [-sa, ca, 0], [0, 0, 1]])
                k = np.arange((n + 1) ** 2).reshape(n + 1, n + 1); b = len(whole.v); whole.v += q.tolist()
                whole.f += [[b + int(i) for i in f] for f in np.stack([k[:-1, :-1], k[1:, :-1], k[1:, 1:], k[:-1, 1:]], -1).reshape(-1, 4)]
        return s.add(np.array(whole.v) + np.asarray(c), whole.f, color)

    def tinted(s, amount, scale, seed=0):
        """Breaks the flat colour with stains."""
        v = np.array(s.v); k = 1 + amount * fbm(v * scale + seed, 4)
        s.c = np.clip(np.array(s.c) * k[:, None], 0, 1).tolist(); return s

    def object(s, name, smooth=True, weld=0.0):
        me = bpy.data.meshes.new(name); me.from_pydata(s.v, [], s.f); me.update()
        a = me.color_attributes.new('Color', 'FLOAT_COLOR', 'POINT')
        a.data.foreach_set('color', np.column_stack([np.array(s.c), np.ones(len(s.v))]).astype('f4').ravel())
        o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
        m = bpy.data.materials.new(name); me.materials.append(m)
        me.polygons.foreach_set('use_smooth', [smooth] * len(me.polygons))
        if any(s.w) and name != 'Face':   # cloth and leather carry a weave; the near side sees x and z
            uv = me.uv_layers.new(name='Weave'); v = np.array(s.v); k = np.zeros(len(me.loops), 'i4'); me.loops.foreach_get('vertex_index', k)
            uv.data.foreach_set('uv', np.stack([v[k, 0] + .6 * v[k, 1] + 2, v[k, 2] + 2], 1).astype('f4').ravel())
        if any(s.w):
            for b in {k for w in s.w for k in w}: o.vertex_groups.new(name=b)
            for i, w in enumerate(s.w):
                for b, x in w.items(): o.vertex_groups[b].add([i], x, 'REPLACE')
        if weld:
            import bmesh
            bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=weld); bm.to_mesh(me); bm.free()
        return o


def cloth(p, pin, faces_shape, slack=1.03, steps=260, floor=None, gravity=.0011):
    """Lets a sheet hang: p (n,m,3), pin mask (n,m). floor(x,y) -> height it lies on."""
    n, m = faces_shape; q = p.reshape(-1, 3).copy(); old = q.copy(); free = (~pin).reshape(-1).astype(float)
    ix = np.arange(n * m).reshape(n, m); sets = []
    for di, dj, k in ((0, 1, 1), (1, 0, 1), (1, 1, .3), (1, -1, .3), (0, 2, .12), (2, 0, .12)):
        a = ix[:n - di, (0 if dj >= 0 else -dj):(m - dj if dj > 0 else m)]
        b = ix[di:, (dj if dj >= 0 else 0):(m if dj >= 0 else m + dj)]
        a, b = a.ravel(), b.ravel(); L = np.linalg.norm(q[a] - q[b], axis=1) * slack
        sets.append((a, b, L, k))
    for s in range(steps):
        vel = (q - old) * .97; old = q.copy(); q = q + (vel + [0, 0, -gravity]) * free[:, None]
        for _ in range(14):
            d = np.zeros_like(q); cnt = np.zeros(len(q))
            for a, b, L, k in sets:
                e = q[b] - q[a]; l = np.linalg.norm(e, axis=1) + 1e-9; w = free[a] + free[b] + 1e-9
                c = (e / l[:, None]) * ((l - L) / w * k)[:, None]
                np.add.at(d, a, c * free[a][:, None]); np.add.at(d, b, -c * free[b][:, None])
                np.add.at(cnt, a, 1); np.add.at(cnt, b, 1)
            q += d / np.maximum(cnt, 1)[:, None] * 1.9
            if floor is not None:
                h = floor(q[:, 0], q[:, 1]) + .012; low = q[:, 2] < h
                q[low & (free > 0), 2] = h[low & (free > 0)]
    return q.reshape(n, m, 3)


def occlude(objects, casters, rays=40, far=1.6, strength=.85):
    """Darkens each vertex colour by how much of the sky the neighbours hide."""
    vs, fs = [], []
    for o in casters:
        b = len(vs); vs += [tuple(v.co) for v in o.data.vertices]; fs += [[b + i for i in p.vertices] for p in o.data.polygons]
    tree = BVHTree.FromPolygons(vs, fs)
    u = rng.random((rays, 2)); r = np.sqrt(u[:, 0]); th = u[:, 1] * 2 * math.pi
    hemi = np.stack([r * np.cos(th), r * np.sin(th), np.sqrt(1 - u[:, 0])], 1)
    for o in objects:
        me = o.data; col = me.color_attributes['Color']; c = np.zeros(len(me.vertices) * 4, 'f4'); col.data.foreach_get('color', c); c = c.reshape(-1, 4)
        for i, v in enumerate(me.vertices):
            if v.co.length > 40: continue
            n = v.normal; t = n.orthogonal().normalized(); b = n.cross(t); hit = 0.
            at = v.co + n * .02
            for h in hemi:
                d = tree.ray_cast(at, t * h[0] + b * h[1] + n * h[2], far)[3]
                if d is not None: hit += 1 - d / far
            c[i, :3] *= 1 - strength * min(1, hit / rays * 1.35)
        col.data.foreach_set('color', c.ravel())


def sunlit(objects, casters, sun, far=60.):
    """Writes into each vertex colour's alpha whether the sun reaches it. Returns the tree of all casters."""
    vs, fs = [], []
    for o in casters:
        b = len(vs); vs += [tuple(v.co) for v in o.data.vertices]; fs += [[b + i for i in p.vertices] for p in o.data.polygons]
    tree = BVHTree.FromPolygons(vs, fs); sun = Vector(sun).normalized()
    for o in objects:
        me = o.data; col = me.color_attributes['Color']; c = np.zeros(len(me.vertices) * 4, 'f4'); col.data.foreach_get('color', c); c = c.reshape(-1, 4)
        for i, v in enumerate(me.vertices):
            n = v.normal if v.normal.dot(sun) > 0 else -v.normal
            c[i, 3] = tree.ray_cast(v.co + n * .03 + sun * .05, sun, far)[3] is None
        col.data.foreach_set('color', c.ravel())
    return tree, sun


def save(path, objects):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objects: o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_format='GLB', export_yup=True, export_apply=False,
                              export_vertex_color='ACTIVE', export_materials='EXPORT', export_animations=False, export_skins=True)
