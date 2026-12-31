"""What the first well remembers and what is left of it: things that stand only then, or only now."""
from desert import *
ADOBE, INK = lin('cf8f62'), lin('1a0f0c')


class Memory(Place):
    def __init__(s, *a, **k):
        super().__init__(*a, **k)
        for when in ('Then', 'Now'):
            for what in ('Stone', 'Wood', 'Fabric', 'Goods'): s.parts[when + what] = Mesh()

    def _as(s, when, make):
        """Builds with the usual tools, but into the parts of one time."""
        kept = s.parts; s.parts = {**kept, **{k: kept[when + k] for k in ('Stone', 'Wood', 'Fabric', 'Goods')}}
        make(); s.parts = kept

    then = lambda s, make: s._as('Then', make)
    now = lambda s, make: s._as('Now', make)

    def planks(s, x0, x1):
        """A footbridge of the old village; of it only the posts are left."""
        W = s.parts['ThenWood']; n = int((x1 - x0 + .5) / .34); w = (x1 - x0 + .5) / n
        for i in range(n): W.box((x0 - .25 + (i + .5) * w, rng.uniform(-.03, .03), -.05), (w * .93, 1.9, .09), WOOD * rng.uniform(1.2, 1.7), .012, rng.uniform(-.015, .015), 2, .1)
        for y in (-.8, .8):
            W.tube([(x0 - .3, y, -.16), (x1 + .3, y, -.16)], .07, WOOD, 6)
            t = np.linspace(0, 1, 12); s.parts['ThenFabric'].tube(np.stack([x0 - .1 + (x1 - x0 + .2) * t, np.full(12, y), .95 - .9 * t * (1 - t)], 1), .018, ROPE, 5)
            for x in (x0 - .1, x1 + .1): s.parts['Wood'].tube([(x, y, -.4), (x, y, 1.05)], .055, WOOD, 7)
        s.eras.append([x0 - .1, -.3, x1 + .1, 0, 1])

    def garden_wall(s, x0, x1, top, foot=0.):
        """A wall right across the way, and the two stumps of it that still stand."""
        lays = int((top - foot) / .48); h = (top - foot) / lays
        for lay in range(lays):
            for k, y in enumerate(np.arange(-1.5, 2.6, .85)):
                s.block((x0 + x1) / 2, y + (.4 if lay % 2 else 0), foot + (lay + .5) * h, x1 - x0, .84, h * .985, 1, 0, 3, .09, 0, .02, 'ThenStone')
        v = s.parts['ThenStone']
        s.block((x0 + x1) / 2, .4, top + .08, x1 - x0 + .2, 4.6, .14, 1.1, 0, 4, .1, 0, .02, 'ThenStone')
        for lay in range(4): s.block((x0 + x1) / 2, 2.5, foot + .24 + lay * .46, x1 - x0, 1.1 - lay * .15, .46, .8, .02, 3, .12, 0, .05, 'NowStone')
        s.block((x0 + x1) / 2, -1.7, foot + .2, x1 - x0, .7, .42, .8, .1, 3, .12, 0, .05, 'NowStone')
        s.eras.append([x0, foot, x1, top, 1])

    def heap(s, x0, x1, top, part='NowStone', at=0.):
        """Fallen stone across the way."""
        m = (x0 + x1) / 2
        for k in range(46):
            u, y, z = rng.uniform(-1, 1), rng.uniform(-1.2, 2.4), rng.uniform(0, 1); w = (x1 - x0) / 2 * (1 - z * .5)
            q = rng.uniform(.5, .95); s.block(m + u * (w - q * .3) + at, y, top * z * .82 + .2, q * 1.25, q * 1.1, q * .8, rng.uniform(.6, 1.), rng.uniform(-1, 1), 3, .14, rng.uniform(-.35, .35), .06, part)

    def house(s, x, y=3.6, w=4., d=2.6, h=2.9, dye='c0563a', door=.2):
        """A house of clay with a door, a window and an awning; and the corner of it that is left."""
        T = s.parts['ThenStone']; W = s.parts['ThenWood']; z = s.at(x, y) - .2
        T.box((x, y, z + h / 2), (w, d, h), ADOBE, .035, 0, 9, .05); T.box((x, y, z + h + .02), (w + .12, d + .12, .26), ADOBE * 1.08, .03, 0, 7, .1)
        T.box((x + w * .24, y + .2, z + h + .62), (w * .42, d * .6, 1.1), ADOBE * .95, .03, 0, 5, .06)
        f = y - d / 2 - .02; dx = x + (door - .5) * w * .9 + .5
        s.parts['ThenGoods'].box((dx, f, z + 1.05), (.86, .10, 1.9), INK, .0, 0, 2, .1); W.box((dx, f - .05, z + 2.06), (1.15, .14, .12), WOOD, .01, 0, 3, .1)
        for sg in (-1, 1): W.box((dx + sg * .5, f - .05, z + 1.02), (.10, .13, 2.0), WOOD, .01, 0, 3, .1)
        wx = x + (.62 - door) * w * .9 + .1; s.parts['ThenGoods'].box((wx, f, z + 1.75), (.62, .08, .62), lin('ffb040') * .8, 0, 0, 2, .1)
        for g in (-.16, .16): W.box((wx + g, f - .05, z + 1.75), (.04, .06, .66), WOOD, 0, 0, 2, .1)
        for k in range(6): W.tube([(x - w * .42 + k * w * .168, f + .1, z + h - .28), (x - w * .42 + k * w * .168, f - .34, z + h - .28)], .055, WOOD, 7)
        kept = s.parts; s.parts = {**kept, 'Fabric': kept['ThenFabric']}
        s.sheet(dx, f - .55, 1.7, 1.1, z + 2.3, dye, [(u, .97, z + 2.45) for u in np.linspace(.02, .98, 6)] + [(u, .03, z + 2.12 - .05 * math.sin(math.pi * u)) for u in np.linspace(.02, .98, 6)], 1.03, 16, 10, 0., 40); s.parts = kept
        for sg in (-.8, .8): W.tube([(dx + sg, f - 1.05, z), (dx + sg, f - 1.05, z + 2.12)], .035, WOOD, 6)
        for lay in range(6): # now
            k = 5 - lay
            for i in range(k): s.block(x - w / 2 + .45 + i * .8, f + .3, z + .25 + lay * .42, .8, .5, .42, rng.uniform(.6, .9), rng.uniform(-.03, .03), 3, .12, 0, .05, 'NowStone')
            if lay < 3: s.block(x + w / 2 - .3, y - .3 + lay * .2, z + .25 + lay * .42, .6, 1.5 - lay * .3, .42, .75, 0, 3, .12, 0, .05, 'NowStone')
        for k in range(7): s.block(x + rng.uniform(-w / 2, w / 2), f - rng.uniform(.1, .9), z + .22, rng.uniform(.25, .5), .4, .28, .7, rng.uniform(-1, 1), 2, .16, rng.uniform(-.3, .3), .05, 'NowStone')

    def palms(s, *all_):
        for a in all_: s.palm(*a)


def well_walls(p, seed=3):
    """No horizon down here: the well's own wall, far off, courses of giant stone."""
    r = np.random.default_rng(seed); M = p.parts['FarStone']; m = (p.first + p.last) / 2
    for k in range(17):
        x = m + (k - 8) * 6.6; hgt = 6.5 + 4.5 * abs(math.sin(k * 1.7 + seed)) + r.uniform(0, 2)
        for lay in range(int(hgt / 2.1)): M.box((x + (1.6 if lay % 2 else 0) + r.uniform(-.2, .2), 44 + r.uniform(-.8, .8) + 3 * math.cos((k - 8) * .3), 1 + lay * 2.1), (6.4, 3., 2.05), STONE * r.uniform(.8, 1.05), .16, 0, 4, .08)
    p.arch(p.first + 12, 25, 4.8, 5.4, 1.6); p.arch(p.last - 11, 27, 5., 5.6, 1.6)
    for k in range(3): p.column(m + r.uniform(-16, 16), 24 + r.uniform(0, 3), r.uniform(3.5, 6.5), .75, None, 'FarStone')


def begin(): bpy.ops.wm.read_factory_settings(use_empty=True)
