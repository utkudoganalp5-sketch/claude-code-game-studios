"""Up out of a dug street, over the roofs: two shafts, two gaps. Run: python roofs.py <folder>"""
from city import *
begin(); p = City(-12., 46., gaps=((16., 19.8), (25.2, 26.9)), streets=[(-11., 4.2, 2.4)])
p.solids.append([-11., -6, 4.2, -2.4]); p.cliff(4.2, 1, 2.9); p.cliff(-11., -1, 2.9)
for i in range(13):
    for k in range(5): p.block(-10.5 + i * 1.2, -1.9 + k * 1.15, -2.47, 1.18, 1.13, .2, rng.uniform(.75, 1.), rng.uniform(-.01, .01), 3, .1)
p.buried(-7.6, 3.9, 4.2, 2.6, 2.9, .3, '8c5a3a', .3); p.buried(-2.6, 3.9, 4.4, 2.6, 3.0, .3, '7a4a66', .7); p.buried(2.2, 4.1, 3.6, 2.6, 2.6, .3, '4a5a86', .3)
for a, s_ in ((16., -1), (19.8, 1), (25.2, -1), (26.9, 1)): p.cliff(a, s_, 6.)
p.block(16.95, 0, -4.3, 1.5, 2.3, 5., .8, 0, 6, .06)  # the shaft in the gap
# what looks out of the sand up here: domes, chimneys, the top floors
p.dome(8.0, 4.0, .9, 1.3); p.dome(12.6, 4.6, .8, 1.1); p.dome(23.0, 4.2, .8, 1.2); p.dome(37.0, 4.3, .9, 1.4); p.tower(14.4, 4.8, 4.6, 1.5); p.tower(28.6, 5.4, 7.6, 1.8); p.tower(42.4, 5, 6, 1.6)
p.buried(32.6, 4.4, 4.6, 2.6, 2.9, 1.5, '8c3f4a', .3); p.buried(4.9, 5.8, 3.4, 2.4, 2.9, 1.3, '4f7a78', .6)
for x, h in ((6.6, 2.6), (11.4, 2.4), (31.0, 2.7), (39.6, 2.6)): p.pole(x, 2.2, h)
p.sheet(9., 2.25, 4.6, .12, 2.3, 'c89b3a', [(u, v, 2.55 - .35 * math.sin(math.pi * u)) for u in np.linspace(.02, .98, 7) for v in (0, 1)], 1.0, 30, 4, 0., 40)
for x, y, h, c, t in ((7.4, 2.0, .6, '9c5a38', 0), (10.6, 1.9, .5, '5f8fa8', 1.45), (22.4, 2.0, .6, 'b8794a', 0), (33.8, 2.0, .6, '7a5c9c', 0), (40.6, 2, .5, '9c5a38', 1.45)): p.jar(x, y, h, c, t)
for x, y, r in ((23, -2.6, .3), (30, -2.7, .3), (37, -2.6, .33)): p.rock(x, y, r, x * 3)
SCENE('roofs', p, 43)
