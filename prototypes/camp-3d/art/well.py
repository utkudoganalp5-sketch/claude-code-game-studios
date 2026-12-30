"""The dry well, the ledge, the crust and the broken bridge. Run: python well.py <folder>"""
from desert import *
bpy.ops.wm.read_factory_settings(use_empty=True)
p = Place(-10., 38., gaps=((15.6, 20.0), (23.8, 30.2)))
# the well: a ring of stones, two posts, a beam, a rope that ends in nothing
for lay in range(3):
    for k in range(12):
        a = (k + .5 * (lay % 2)) * math.pi / 6; p.block(.6 + .80 * math.cos(a), 1.75 + .72 * math.sin(a), .13 + lay * .25, .43, .30, .245, rng.uniform(.8, 1.1), a + math.pi / 2, 3, .14, 0, .02)
p.parts['Rocks'].ball((.6, 1.75, .30), (.66, .6, .14), SANDC, 20, 8)
for x in (-.35, 1.55): p.pole(x, 1.75, 2.35, .07)
W = p.parts['Wood']; W.tube([(-.6, 1.75, 2.25), (.6, 1.75, 2.29), (1.8, 1.75, 2.25)], .065, WOOD, 9); W.tube([(.35, 1.75, 2.28), (.85, 1.75, 2.28)], .12, WOOD * .8, 12)
p.parts['Rope'].tube([(.6, 1.66, 2.3), (.61, 1.66, 1.5), (.58, 1.64, .95)], .014, ROPE, 6)
W.rings([(1.0, .58, 1.64, .15, .15), (.98, .58, 1.64, .155, .155), (.74, .58, 1.64, .12, .12), (.73, .58, 1.64, .1, .1)], WOOD * 1.1, 16)
p.jar(2.3, 1.7, .5, '9c5a38', 1.45); p.jar(-1.3, 1.5, .42, 'b8794a')
# the ledge, a step behind it
p.terrace(8.8, 13.6, 2.0); p.terrace(13.6, 14.6, 1.0)
p.column(9.8, 2.9, 4.2, .4, 0); p.column(12.9, 3.0, 2.9, .4, 0); p.wall(10.4, 12.6, 2.7, 3.5)
p.pole(11.0, 1.5, 4.6); p.sheet(11.75, 1.5, 1.4, .1, 4.2, '8c3a34', [(0, 0, 4.5), (0, 1, 4.5), (0, .5, 4.5)], 1.0, 20, 4, 0., 40)
for x, s_ in ((15.6, -1), (20.0, 1), (23.8, -1), (30.2, 1)): p.cliff(x, s_)
# what is left of the bridge
for x in (23.35, 30.65):
    for y in (-.75, .75): p.pole(x, y, 1.25, .075)
for y in (-.75, .75):
    for a, b in ((23.35, 25.0), (30.65, 29.3)): p.parts['Rope'].tube([(a, y, 1.1), ((a + b) / 2, y, .62), (b, y, -.9), (b, y, -1.9)], .022, ROPE, 6)
for x, z, t in ((24.3, -.35, .5), (24.62, -.8, 1.0), (29.75, -.4, -.6)): p.parts['Wood'].box((x, 0, z), (.34, 1.5, .05), WOOD, .01, .05, 3, .1, t)
p.column(33.6, 2.9, 2.2, .42, 0); p.block(35.2, 2.2, .35, 1.1, .9, .8, .9, .3); p.arch(35.5, 9, 4.2, 4.2, 1.4)
for x, y, r in ((-4.5, 1.8, .6), (4.4, 1.9, .5), (5.1, 2.3, .3), (21.6, 1.9, .45), (22.2, -2.4, .3), (32., -2.6, .35), (7.3, -2.8, .28), (-7, -2.4, .3)): p.rock(x, y, r, x * 3)
p.pyramid(20, 80, 40, 27); p.pyramid(-18, 92, 32, 19, 16); p.pyramid(52, 90, 34, 23)
p.arch(5, 26, 4.6, 5.0, 1.6)
for x, y, h in ((14, 25, 6.0), (17, 26, 3.4), (28, 24, 5.0), (-9, 28, 5)): p.column(x, y, h, .75, None, 'FarStone')
for a in ((-3.6, 3.2, 5.4, .5, 1), (3.6, 4.8, 4.8, -.5, 2), (21.8, 3.4, 5.6, .7, 5), (22.9, 4.6, 4.2, -.5, 6, .9), (33.4, 4.4, 5.4, -.7, 7), (-8.4, 5, 4.8, .5, 8)): p.palm(*a)
p.scatter(clear=((-1, 2.4), (8.5, 14.8))); p.bake(sys.argv[1], 'well')
