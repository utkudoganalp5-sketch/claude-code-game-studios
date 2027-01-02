"""The run from the storm, the last gate, and the palace beyond it. Run: python storm.py <folder>"""
from city import *
begin(); p = City(-10., 92., gaps=((24., 25.8), (36.6, 41.4)))
for x in (10., 31.6, 60.8): p.low_wall(x)
for x in (16.6, 54.0): p.low_gate(x)
for a, s_ in ((24., -1), (25.8, 1), (36.6, -1), (41.4, 1)): p.cliff(a, s_, 6.)
p.roofline(47.4, 50.6, 1.0, False)
for i, a in enumerate(((-5.4, .9, '8c5a3a'), (4.6, .8, '7a4a66'), (20.4, 1.1, '4a5a86'), (29.4, .7, '8c3f4a'), (44.4, 1., '4f7a78'), (57.4, .9, '8c6a3a'), (64.6, 1.2, '6a4a7a'))): p.buried(a[0], 4.1, 4.3, 2.6, 2.9 + .1 * (i % 3), a[1], a[2], (.3, .7)[i % 2])
p.dome(20.4, 4.4, 3., 1.1); p.dome(57.4, 4.4, 3.1, 1.2); p.tower(12.6, 5.4, 8, 1.7); p.tower(34, 5.6, 7, 1.7); p.tower(51.4, 5.6, 9, 1.8)
# the city wall and its gate
for y in (1.75, -1.75):
    for lay in range(6): p.block(70., y, .3 + lay * .6, 1.3 - .04 * lay, 1.0, .6, rng.uniform(.85, 1.1), 0, 5, .08)
p.block(70., 0, 3.9, 1.5, 4.6, .8, .98, 0, 8, .06); p.block(70., 0, 4.6, 1.1, 3.6, .6, .9, 0, 7, .08)
for lay in range(11):
    for k in range(6): p.block(70. + rng.uniform(-.05, .05), 2.9 + k * 1.5, .25 + lay * .55, .95, 1.48, .54, rng.uniform(.75, 1.0), 0, 4, .08)
for x, y, r in ((7, -2.7, .3), (28, -2.6, .3), (45, -2.7, .32), (58, -2.6, .3), (74, 2.2, .5), (80, 2.6, .7), (78, -2.6, .3)): p.rock(x, y, r, x * 3)
for a in ((76.4, 4.2, 5.2, .5, 91), (86, 5.0, 4.8, -.5, 92)): p.palm(*a)
p.skyline(45); F = p.parts['FarStone']; v = np.array(F.v); far = set(np.where(v[:, 0] > 66)[0].tolist()); F.f = [f for f in F.f if f[0] not in far] # beyond the wall there is only sand
palace(p, 100., 74., 1.05)
p.scatter(140, 24); p.bake(sys.argv[1], 'storm')
