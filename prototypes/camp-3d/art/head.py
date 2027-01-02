"""The hero's head: a sculpted face, eyes that sit in their lids, hair, and rings of cloth without a seam. +x is forward."""
from shapes import *
SKIN, LIP, IRIS, HAIR, WHITE = (lin(h) for h in ('bd8560', '9c5547', '6a3c1c', '241613', 'efe4d6'))
step = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((np.asarray(x, float) - a) / (b - a), 0, 1))
EYE, BALL = np.array((.0, .0315, .0115)), .0172


def hump(y, z, y0, z0, sy, sz): return np.exp(-((y - y0) / sy) ** 2 - ((z - z0) / sz) ** 2)


def sculpt(d):
    """Unit directions -> points of the face, in metres round the middle of the head."""
    x, y, z = d.T; p = d * (.088, .078, .113); f = step(.05, .55, x); a = np.abs(p[:, 1])
    p[:, 1] *= 1 - .30 * step(-.25, -1, z) * 1.0 - .03 * step(.2, .9, z); a = np.abs(p[:, 1]); h = p[:, 2]
    g = lambda y0, z0, sy, sz: hump(a, h, y0, z0, sy, sz)
    line = lambda z0, sz, sy: np.exp(-((h - z0) / sz) ** 2 - (a / sy) ** 2)
    out = .0038 * g(.026, .034, .024, .0095) + .002 * g(0, .045, .03, .02)          # brow
    out -= .0125 * g(.0315, .0115, .0185, .0145)                                     # eye sockets
    nose = np.interp(h, [-.0345, -.031, -.0235, -.016, .004, .022, .036], [0, .005, .0155, .0145, .0075, .0035, 0])
    wide = np.interp(h, [-.034, -.022, 0, .03], [.0115, .0105, .0078, .009]); out += nose * np.exp(-(a / wide) ** 2)
    out += .0065 * g(.0118, -.0255, .0052, .0058) - .003 * g(.0063, -.0325, .0032, .0022)   # wings and nostrils
    out += .0062 * g(.041, -.020, .020, .018) - .0015 * g(.046, -.050, .014, .022)   # cheekbones, and below them
    out += .0058 * g(0, -.052, .026, .019) + .0040 * line(-.0462, .0044, .017) + .0048 * line(-.0565, .0052, .0145)   # lips
    out -= .0046 * line(-.0512, .0015, .0175) + .0022 * g(0, -.0395, .0030, .0045) + .0030 * line(-.0650, .0042, .015) + .0012 * g(.0225, -.0515, .0035, .0035)
    out += .0085 * g(0, -.083, .021, .0150) + .0030 * g(.030, -.078, .016, .016)     # chin and jaw
    p[:, 0] += out * f; return p


def directions():
    """Rows and columns close together where the features are."""
    z = np.unique(np.r_[np.cos(np.linspace(0, math.pi, 30)), np.linspace(-.66, .42, 84)])[::-1]
    t = np.unique(np.r_[np.linspace(-math.pi, math.pi, 33)[:-1], np.linspace(-1.02, 1.02, 92)])
    r = np.sqrt(np.clip(1 - z ** 2, 0, 1)); return np.stack([r[:, None] * np.cos(t), r[:, None] * np.sin(t), np.repeat(z[:, None], len(t), 1)], -1)


def patch(rows, centre, r, keep, colour, w, M):
    """The part of a ball (its pole looks forward) for which keep(y, z, x) holds."""
    n, m = rows.shape[:2]; d = rows.reshape(-1, 3); f = []
    for i in range(n - 1):
        for j in range(m):
            q = [i * m + j, i * m + (j + 1) % m, (i + 1) * m + (j + 1) % m, (i + 1) * m + j]
            if keep(*d[q].mean(0)[[1, 2, 0]]): f.append(q)
    M.v, b = M.v + (np.asarray(centre) + d * r).tolist(), len(M.v); M.f += [[b + i for i in q] for q in f]
    c = np.asarray(colour(d) if callable(colour) else np.tile(colour, (len(d), 1))); M.c += c.tolist(); M.w += [w(p) for p in d]


def loop(M, path, r, axis, colour, w, n=10, flat=1.0):
    """A closed ring of cloth. axis: the way that never lies along it."""
    path = np.asarray(path, float); m = len(path); r = np.broadcast_to(r, m); t = np.roll(path, -1, 0) - np.roll(path, 1, 0); t /= np.linalg.norm(t, axis=1)[:, None]
    b = np.cross(t, axis); b /= np.linalg.norm(b, axis=1)[:, None]; a = np.cross(b, t); th = np.arange(n) * 2 * math.pi / n
    p = path[:, None] + r[:, None, None] * (np.cos(th)[None, :, None] * a[:, None] + flat * np.sin(th)[None, :, None] * b[:, None])
    f = [[i * n + j, i * n + (j + 1) % n, (i + 1) % m * n + (j + 1) % n, (i + 1) % m * n + j] for i in range(m) for j in range(n)]
    M.add(p.reshape(-1, 3), f, colour, w)


def head(H, w):
    """Skin, eyes, brows and hair as one mesh."""
    M = Mesh(); D = directions(); d = D.reshape(-1, 3); p = sculpt(d); y, h = p[:, 1], p[:, 2]; a = np.abs(y); f = step(.1, .6, d[:, 0])[:, None]
    c = np.tile(SKIN, (len(d), 1))
    mix = lambda c, to, k: c + (np.asarray(to) - c) * (np.clip(k, 0, 1)[:, None] * f)
    c = mix(c, SKIN * (1.06, .80, .74), .55 * hump(a, h, .040, -.022, .018, .015)); c = mix(c, SKIN * (1.05, .82, .76), .5 * hump(a, h, 0, -.022, .010, .008))
    c = mix(c, SKIN * .62, .62 * hump(a, h, .0305, .0135, .0185, .0125)); c = mix(c, SKIN * .55, .8 * hump(a, h, .0063, -.0325, .0036, .0026)); c = mix(c, SKIN * .72, .6 * hump(a, h, 0, -.066, .014, .004))
    bow = -.0435 - .0016 * np.exp(-(a / .0035) ** 2); edge = .0165 * np.sqrt(np.clip(1 - ((h + .0512) / .0105) ** 2, 0, 1))
    c = mix(c, LIP, step(.002, -.0015, a - edge) * step(bow + .0008, bow - .0008, h) * step(-.0622, -.0602, h) * .62)
    c = mix(c, LIP * .36, np.exp(-((h + .0512) / .0013) ** 2) * step(.0190, .0155, a))
    n, m = D.shape[:2]; M.add(p + H, [[i * m + j, i * m + (j + 1) % m, (i + 1) * m + (j + 1) % m, (i + 1) * m + j] for i in range(n - 1) for j in range(m)], c, w)
    front = lambda yy, zz: float(p[np.argmin((y - yy) ** 2 + (h - zz) ** 2 + (d[:, 0] < .2) * 9), 0])
    th = np.unique(np.r_[np.linspace(0, math.pi * .62, 40)]); ph = np.arange(44) * 2 * math.pi / 44
    R = np.stack([np.repeat(np.cos(th)[:, None], 44, 1), np.sin(th)[:, None] * np.cos(ph), np.sin(th)[:, None] * np.sin(ph)], -1)
    for s in (1, -1):
        e = EYE * (1, s, 1); e[0] = front(e[1], e[2]) - BALL + .0052; c0 = H + e
        gaze = lambda d: np.arccos(np.clip(d @ (np.array((1, .05 * -s, -.02)) / math.sqrt(1 + .0025 + .0004)), -1, 1))
        def paint(d):
            g = gaze(d); k = WHITE * (1 - .35 * step(.1, .75, d[:, 2]))[:, None]; k = np.where((g < .50)[:, None], IRIS * (.55 + 1.15 * step(.5, .22, g) * step(.5, -.5, d[:, 2]))[:, None], k)
            k = np.where(((g > .44) & (g < .50))[:, None], IRIS * .25, k); return np.where((g < .215)[:, None], np.array((.006, .004, .004)), k)
        patch(R, c0, BALL, lambda *q: True, paint, w, M)
        out = lambda yy: s * yy   # towards the temple
        top = lambda yy: .40 - .62 * (out(yy) - .02) ** 2 * (1.0 if out(yy) > 0 else 1.35) - .02 * out(yy); low = lambda yy: -.40 + .50 * (out(yy) - .08) ** 2
        lid = lambda d: SKIN * (.66 + .30 * step(.42, .95, np.abs(d[:, 2])))[:, None]
        patch(R, c0, BALL * 1.075, lambda yy, zz, xx: zz > top(yy), lid, w, M); patch(R, c0, BALL * 1.055, lambda yy, zz, xx: zz < low(yy), lid, w, M)
        ys = np.linspace(-.90, .90, 20); q = []
        for yy in ys: zz = min(top(yy), .95); xx = math.sqrt(max(.02, 1 - yy * yy - zz * zz)); q.append(c0 + BALL * 1.085 * np.array((xx, yy, zz)))
        k = np.abs(np.linspace(-1, 1, 20)) if s > 0 else np.abs(np.linspace(-1, 1, 20)); M.tube(q, .00175 * (1 - k ** 3) + .0004, HAIR * .5, 6, w)
        M.ball(c0 + BALL * np.array((.965, .16, .27)), .0017, (1, 1, 1), 8, 6, w)
        t = np.linspace(0, 1, 16); yy = .0115 + .0385 * t; zz = .0355 + .0075 * np.sin(t * 2.3) - .0045 * t ** 2 + .0035 * (1 - t) ** 2   # brow
        M.tube([H + (front(s * b, v) + .0012, s * b, v) for b, v in zip(yy, zz)], .0042 * np.interp(t, [0, .12, .5, 1], [.45, .9, 1, .12]), HAIR, 8, w, .9)
    # hair: a cap, and locks swept to one side
    cap = Mesh().ball((0, 0, 0), (.094, .085, .119), HAIR, 40, 26); cap.v = np.array(cap.v); ok = [q for q in cap.f if np.mean([cap.v[i][2] for i in q]) > .060 - .9 * min(0, np.mean([cap.v[i][0] for i in q]) - .03)]
    M.add(cap.v + H + (-.002, 0, .002), ok, HAIR, w)
    for k, (y0, y1, z1, r) in enumerate(((-.050, -.058, .030, .011), (-.040, -.046, .047, .012), (-.026, -.036, .037, .0125), (-.012, -.021, .050, .0125), (.004, -.009, .041, .013), (.018, .007, .053, .0125), (.032, .024, .044, .0125), (.045, .043, .036, .0115), (.054, .060, .022, .0095))):
        t = np.linspace(0, 1, 14); yy = y0 + (y1 - y0) * t ** 1.5; zz = .112 + (z1 - .112) * t
        xx = np.sqrt(np.clip(1 - (yy / .088) ** 2 - (np.minimum(zz, .112) / .1185) ** 2, .02, 1)) * .0935 + .003 + .006 * np.sin(t * 3)
        M.tube(np.stack([xx, yy, zz], 1) + H, r * np.interp(t, [0, .55, .85, 1], [.9, 1, .6, .06]), HAIR * (1 + .35 * (k % 3)), 10, w, .62)
    return M
