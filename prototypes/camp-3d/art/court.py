"""The sunken court of the giant, the stair and the ridge over the caravan's valley. Run: python court.py <folder>"""
from desert import *
bpy.ops.wm.read_factory_settings(use_empty=True)
RIDGE = 2.0
def shape(x, y, z):
    k = smooth(25.3, 25.7, x) * smooth(-2.6, -1.6, y); v = smooth(29, 33, x) * smooth(2.6, 11, y) * (1 - .75 * smooth(40, 62, y)); up = z + RIDGE * k
    return up * (1 - v) + (-3.2 + .25 * np.sin(x * .6 + y * .3)) * v
p = Place(-8., 44., shape=shape)
# paving, half under the sand
for x in np.arange(-3.5, 21.5, 1.25):
    for y in (-1.5, -.25, 1.0, 2.25):
        if rng.random() < .8: p.block(x + rng.uniform(-.06, .06), y, -.105 + rng.uniform(-.02, .012), 1.2, 1.2, .24, rng.uniform(.75, 1.05), rng.uniform(-.03, .03), 4, .06, 0, .02)
# a colonnade that lays bars of shade across the floor
tops = []
for i, (x, h) in enumerate(((-2.4, 5.2), (1.2, 5.2), (4.8, 5.2), (8.4, 3.0), (12.0, 5.2), (15.6, 5.2), (19.2, 3.8))): p.column(x, 3.9, h, .55, 0)
for a, b in ((-2.4, 1.2), (1.2, 4.8), (12.0, 15.6)):
    for k in range(3): p.block(a + (b - a) * (k + .5) / 3, 3.9, 5.85, (b - a) / 3 * .985, 1.3, .75, rng.uniform(.85, 1.05), 0, 5, .07)
p.wall(-3.2, -.6, 4.4, 4.); p.wall(12.6, 15.0, 4.4, 4.5); p.block(8.9, 2.7, .3, 2.2, .9, .85, .95, .35, 7, .1, .12); p.block(10.2, 3.0, .1, 1.2, 1.0, .5, .9, -.3)
# a fallen king's face, looking up
M = p.parts['Stone']; c = np.array([6.8, 6.6, .9])
def face(d, q):
    f = np.clip(-d[:, 1], 0, 1); r = np.ones(len(d)); nose = np.exp(-(d[:, 0] / .13) ** 2) * np.exp(-((d[:, 2] + .02) / .26) ** 2) * f; r += .30 * nose
    for sx in (-1, 1): r -= .12 * np.exp(-((d[:, 0] - sx * .33) / .15) ** 2 - ((d[:, 2] - .20) / .10) ** 2) * f; r += .07 * np.exp(-((d[:, 0] - sx * .33) / .22) ** 2 - ((d[:, 2] - .36) / .06) ** 2) * f
    r -= .08 * np.exp(-(d[:, 0] / .28) ** 2 - ((d[:, 2] + .44) / .035) ** 2) * f; r += .05 * np.exp(-(d[:, 0] / .24) ** 2 - ((d[:, 2] + .38) / .05) ** 2) * f; return q * (r + .03 * fbm(d * 3))[:, None]
M.ball(c, (1.35, 1.25, 1.85), STONE * .95, 54, 40, None, face); M.box(c + [0, .5, 1.75], (2.9, 2.2, .5), STONE * .85, .04, 0, 7, .1); M.box(c + [-1.5, .7, .2], (.5, 1.7, 3.2), STONE * .8, .05, 0, 6, .1); M.box(c + [1.5, .7, .2], (.5, 1.7, 3.2), STONE * .8, .05, 0, 6, .1)
# the way in, the ridge
p.terrace(-5.4, -3.6, 1.0); p.solids[-1] = [-5.4, 0, -3.6, 1.0]
for lay in range(4): 
    for y in (-1.1, .1, 1.3): p.block(25.75, y, .25 + lay * .5, .9, 1.18, .49, rng.uniform(.8, 1.05), 0, 4, .09)
p.solids.append([25.3, 0, 48, RIDGE])
p.column(27.2, 2.6, 1.7, .4); p.pole(30.4, 1.4, 3.6); p.sheet(31.1, 1.4, 1.4, .1, 5.2, '8c3a34', [(0, 0, 5.5), (0, 1, 5.5), (0, .5, 5.5)], 1.0, 20, 4, 0., 40)
for x, y, r in ((22.6, 2.2, .5), (24.2, 2.7, .7), (28.6, 1.9, .4), (38.5, 1.6, .5), (3, -2.8, .3), (13, -2.7, .35), (33, -2.4, .3)): p.rock(x, y, r, x * 3)
p.pyramid(33, 92, 46, 30, 24); p.pyramid(-2, 84, 34, 22, 18); p.pyramid(66, 98, 34, 22, 16); p.arch(14, 22, 5.4, 6, 1.7)
for x, y, h in ((0, 20, 6), (4, 22, 4), (19, 20, 5), (23, 24, 7), (45, 30, 6)): p.column(x, y, h, .8, None, 'FarStone')
for a in ((-6.4, 3.4, 5.4, .6, 21), (22.9, 4.6, 5.0, .5, 22), (28.2, 4.2, 4.6, -.6, 23, .9), (18, 7, 5, .4, 24)): p.palm(*a)
p.scatter(90, 40, clear=((-5.6, 21), )); p.bake(sys.argv[1], 'court')
