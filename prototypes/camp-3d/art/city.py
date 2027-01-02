"""The buried city: clay houses standing to their windows in sand, domes, towers and wind shafts."""
from memory import *


class City(Memory):
    """Here houses still stand whole, so what Memory builds as 'then' goes to the ordinary parts."""
    def __init__(s, *a, streets=(), **k):
        """streets: [(from x, to x, depth)] dug out below the level of the sand."""
        s.streets = [(q[0], q[1]) for q in streets]; s._dug = streets; kept = k.pop('shape', None)
        def shape(x, y, z):
            if kept: z = kept(x, y, z)
            for q0, q1, deep in streets: z = z - (z + deep) * smooth(q0 - .05, q0 + .3, x) * smooth(q1 + .05, q1 - .3, x) * smooth(9, 5, y)
            return z
        super().__init__(*a, shape=shape, **k); s.parts['Clay'] = Mesh()
        for q in ('Wood', 'Fabric', 'Goods'): s.parts['Then' + q] = s.parts[q]
        s.parts['ThenStone'] = s.parts['Clay']
        for q in ('Stone', 'Wood', 'Fabric', 'Goods'): s.parts['Now' + q] = Mesh()

    def bake(s, out, name):
        s.parts = {k: m for k, m in s.parts.items() if k[:4] != 'Then' and k[:3] != 'Now'}; super().bake(out, name)

    def buried(s, x, y=3.9, w=4., d=2.6, h=2.9, sink=.9, dye='8c5a7a', door=.2):
        """A house that stands that deep in the sand."""
        z = s.at(x, y); s.at = lambda *_: z - sink; s.house(x, y, w, d, h, dye, door); del s.at

    def dome(s, x, y, z, r, k=1.):
        C = s.parts['Clay']; C.ball((x, y, z), (r, r, r * 1.05), ADOBE * 1.05 * k, 22, 14); C.box((x, y, z - 1.2), (r * 2.15, r * 2.15, 2.5), ADOBE * k, .03, 0, 6, .07)
        s.parts['Goods'].tube([(x, y, z + r), (x, y, z + r * 1.45)], [.05 * r + .01, .01], lin('d9a24a'), 7)

    def tower(s, x, y, hgt, w=1.5, k=1., part='Clay'):
        z = s.at(x, y) - .4; C = s.parts[part]; n = int(hgt / 1.5)
        for i in range(n):
            q = w * (1 - .035 * i); C.box((x, y, z + (i + .5) * 1.5), (q, q, 1.49), ADOBE * k * rng.uniform(.93, 1.05), .03, 0, 6, .06); C.box((x, y, z + (i + 1) * 1.5), (q + .14, q + .14, .14), ADOBE * 1.1 * k, .015, 0, 4, .1)
            if part == 'Clay' and i % 2: s.parts['Goods'].box((x, y - q / 2, z + (i + .5) * 1.5), (.34, .06, .7), INK, 0, 0, 2, .1)
        C.ball((x, y, z + n * 1.5), (w * .42, w * .42, w * .55), ADOBE * k, 16, 10)

    def roofline(s, x0, x1, top, windows=True):
        """A house one can stand on: clay with a rim, from below the sand to its flat roof."""
        C = s.parts['Clay']; m, w = (x0 + x1) / 2, x1 - x0
        C.box((m, .5, top / 2 - .3), (w, 3.4, top + .58), ADOBE, .02, 0, 10, .05); C.box((m, .5, top - .09), (w + .16, 3.56, .18), ADOBE * 1.12, .01, 0, 8, .08)
        if windows:
            for x in np.arange(x0 + .9, x1 - .6, 1.7): s.parts['Goods'].box((x, -1.21, top - .95), (.5, .07, .7), INK, 0, 0, 2, .1); s.parts['Wood'].box((x, -1.25, top - .56), (.72, .1, .09), WOOD, 0, 0, 2, .1)
        for x in np.arange(x0 + .35, x1, .75): s.parts['Wood'].tube([(x, -1.1, top - .32), (x, -1.48, top - .32)], .05, WOOD, 6)
        s.solids.append([x0, 0, x1, top])

    def low_wall(s, x, top=.95):
        """A wall across the way: one can hide behind it and jump over it."""
        for lay in range(2):
            for k, y in enumerate((-1.1, -.25, .6, 1.45)): s.block(x, y + (.3 if lay else 0), top * (lay + .5) / 2, .62 - .04 * lay, .84, top / 2, rng.uniform(.85, 1.1), rng.uniform(-.02, .02), 4, .1)
        for lay in range(6): s.block(x + rng.uniform(-.04, .04), 2.35, .25 + lay * .5, .66, .8 - .05 * lay, .49, rng.uniform(.8, 1.05), 0, 4, .1)
        s.solids.append([x - .31, 0, x + .31, top])

    def low_gate(s, x):
        """A fallen slab: only a roll goes under it."""
        s.solids.append([x - .45, .82, x + .45, 2.5])
        s.block(x, -.55, 1.23, .92, 2.7, .82, .98, .02, 7, .1, 0, .05); s.block(x - .03, -.6, 2.05, .84, 2.5, .84, .86, -.04, 7, .1, 0, .05); s.block(x, 1.35, .35, 1.0, .9, .95, .9, .1, 6, .1)

    def skyline(s, seed):
        """What still looks out of the sand further off: towers, houses with windows, domes."""
        r = np.random.default_rng(seed); m = (s.first + s.last) / 2; w = s.last - s.first; k = -w / 2 - 14; F = s.parts['FarStone']; D = INK * 2.5
        while k < w / 2 + 20:
            y = r.uniform(21, 30); h = r.uniform(3, 8); z = s.at(m + k, y); x = m + k
            if r.random() < .38:
                q = r.uniform(1.8, 2.7); n = int(h / 2) + 3
                for i in range(-3, n):
                    u = q * (1 - .05 * max(i, 0)); F.box((x, y, z + (i + .5) * 2.), (u, u, 2.), ADOBE * r.uniform(.84, .96), .03, 0, 5, .05); F.box((x, y, z + (i + 1) * 2.), (u + .25, u + .25, .2), ADOBE, .02, 0, 3, .1)
                    if i > 0: F.box((x, y - u / 2, z + (i + .5) * 2.), (.42, .1, .95), D, 0, 0, 2, .1)
                F.ball((x, y, z + n * 2.), (u * .5, u * .5, u * .62), ADOBE * .95, 18, 10)
            else:
                b = r.uniform(4, 7); F.box((x, y, z + h / 2 - 3.5), (b, 4, h + 7), ADOBE * r.uniform(.8, .95), .05, 0, 7, .05); F.box((x, y, z + h), (b + .3, 4.3, .35), ADOBE, .03, 0, 4, .08)
                for zz in np.arange(z + h - 1.5, z + .8, -2.1):
                    for xx in np.arange(x - b / 2 + .9, x + b / 2 - .5, 1.45):
                        if r.random() < .75: F.box((xx, y - 2.02, zz), (.45, .1, .8), D if r.random() < .93 else lin('ffb040'), 0, 0, 2, .1)
                for xx in np.arange(x - b / 2 + .2, x + b / 2, .8): F.box((xx, y - 1.9, z + h + .32), (.42, .3, .4), ADOBE, .01, 0, 2, .1)
                if r.random() < .45: F.ball((x, y, z + h), (b * .32, b * .32, b * .36), ADOBE * .95, 20, 12)
            k += r.uniform(4.5, 8.5)


def palace(p, x, y, sc=1.):
    """The Mirror Palace: tall facets of glass."""
    G = p.parts['Mirror'] = Mesh(); z = p.at(x, y) - 2
    for dx, h, r in ((0, 30, 3.2), (-5.5, 21, 2.3), (5.5, 22, 2.4), (-10, 14, 2.), (10.5, 15, 2.1), (-2.8, 25, 1.6), (2.9, 26, 1.7), (-14.5, 9, 1.7), (15, 9.5, 1.8)):
        h *= sc; r *= sc; G.rings([(z + h * 1.28, x + dx * sc, y, .03, .03), (z + h, x + dx * sc, y, r * .72, r * .72), (z + h * .97, x + dx * sc, y, r * .9, r * .9), (z + h * .5, x + dx * sc, y, r * .84, r * .84), (z - 9, x + dx * sc, y, r, r)], lin('ffe9c4'), 7)


SCENE = lambda name, p, seed, tufts=14: (p.skyline(seed), p.scatter(90, tufts), p.bake(sys.argv[1], name))
