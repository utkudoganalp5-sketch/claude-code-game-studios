"""Where the caravan rested, the weight gate, the sleepers and the passage. Run: python rest.py <folder>"""
from desert import *
bpy.ops.wm.read_factory_settings(use_empty=True)
p = Place(-10., 46.)
# the caravan's camp: an awning, a broken cart, cold ashes
for x, y, h in ((-3.2, 1.6, 2.1), (-.2, 1.6, 2.2), (-3.2, 3.9, 1.7), (-.2, 3.9, 1.6)): p.pole(x, y, h)
p.sheet(-1.7, 2.75, 3.3, 2.6, 2.0, '4a4a86', [(.05, .06, 2.1), (.95, .06, 2.2), (.05, .94, 1.7), (.95, .94, 1.6), (.5, .06, 1.95)], 1.05)
p.sheet(-1.6, 2.6, 2.4, 1.5, .1, '8c2f2a', [], 1., 20, 16, 0., 50)
W = p.parts['Wood']; cx, cy = 3.7, 1.95
for x, y, tilt in ((cx - .75, cy - .62, 0), (cx + .85, cy - .62, .5)):
    t = np.linspace(0, 2 * math.pi, 25); W.tube(np.stack([x + .48 * np.cos(t), np.full(25, y) + tilt * .5 * np.sin(t), .47 + .48 * np.sin(t) * (1 - tilt * .3)], 1), .045, WOOD * .8, 7)
    for a in np.arange(6) * math.pi / 3: W.tube([(x, y, .47), (x + .46 * math.cos(a), y + tilt * .5 * math.sin(a), .47 + .46 * math.sin(a) * (1 - tilt * .3))], .02, WOOD, 5)
W.box((cx, cy, .72), (2.1, 1.05, .08), WOOD, .01, 0, 5, .1, .07)
for y in (cy - .5, cy + .5): W.box((cx, y, .95), (2.1, .05, .30), WOOD * 1.1, .01, 0, 5, .1, .07)
W.tube([(cx + 1.0, cy, .66), (cx + 2.1, cy - .1, .12)], .04, WOOD, 7)
for x, y, h, c in ((3.2, 1.95, .5, '9c5a38'), (3.7, 2.1, .42, 'b8794a'), (5.6, 1.6, .55, '8a4a33'), (.7, 1.5, .4, 'b8794a')): p.jar(x, y, h, c, 1.45 if x == 5.6 else 0)
v = np.array(p.parts['Goods'].v); v[(v[:, 0] > 2.8) & (v[:, 0] < 4.2), 2] += .76; p.parts['Goods'].v = v.tolist()
for k in range(10): a = k * .628; p.rock(1.9 + .42 * math.cos(a), 1.15 + .36 * math.sin(a), .11, k * 3, .6, .2)
for k in range(5): a = k * 1.25; p.parts['Logs'].tube([(1.9 + .3 * math.cos(a), 1.15 + .26 * math.sin(a), .05), (1.9, 1.15, .13)], .035, lin('1c1512'), 7)
p.pole(6.6, 1.9, 4.3); p.sheet(7.35, 1.9, 1.4, .1, 4.0, '2b2f6e', [(0, 0, 4.2), (0, 1, 4.2), (0, .5, 4.2)], 1.0, 20, 4, 0., 40)
# the gateway in its wall
for y in (1.75, -1.75): 
    for lay in range(6): p.block(13.2, y + (0 if y > 0 else .1), .3 + lay * .6, 1.25 - .04 * lay, 1.0, .6, rng.uniform(.85, 1.1), 0, 5, .08)
    if y < 0: p.parts['Stone'].v = [q for q in p.parts['Stone'].v]
p.block(13.2, 0, 3.75, 1.5, 4.6, .7, .98, 0, 8, .06); p.block(13.2, 0, 4.3, 1.1, 3.6, .45, .9, 0, 7, .08)
for lay in range(7): 
    for k in range(4 - lay // 3): p.block(13.2 + rng.uniform(-.05, .05), 3.0 + k * 1.4, .25 + lay * .55, .8, 1.38, .54, rng.uniform(.75, 1.0), 0, 4, .08)
# the bone hall where they sleep
for x0, x1, h in ((17.6, 20.4, 4.), (22.6, 25.4, 4.5), (27.6, 30.2, 4.)): p.wall(x0, x1, 2.2, h)
for x, y in ((21.4, 3.0), (26.4, 3.1), (31.6, 3.0)):
    for k in range(5):
        q = np.linspace(0, 1, 16); c = 1 - .12 * abs(k - 2); xx = x - 1.3 + k * .62; p.parts['Stone'].tube(np.stack([xx + .5 * np.sin(q * 2.2), y + 1.4 * np.sin(q * 3.0) - .9, 3.6 * c * np.sin(q * 1.75)], 1), np.linspace(.12, .035, 16), lin('cdb592'), 8)
# the passage: two rows of pillars under a roof, and the low slab
for x in (35.6, 37.6, 39.6): p.column(x, 2.3, 3.0, .38, 0)
for x in (35.2, 36.9, 38.6): p.block(x + .4, 2.3, 3.6, 1.72, 1.1, .6, rng.uniform(.85, 1.05), 0, 5, .08)
p.wall(35.8, 39.4, 2.9, 3.)
GATE = (41.4, 42.3, .82, 2.5); p.solids.append([GATE[0], GATE[2], GATE[1], GATE[3]])
p.block(41.85, -.55 + .0, 1.23, .92, 2.7, .82, .98, .02, 7, .1, 0, .05); p.block(41.82, -.6, 2.05, .84, 2.5, .84, .86, -.04, 7, .1, 0, .05); p.block(41.85, 1.35, .35, 1.0, .9, .95, .9, .1, 6, .1); p.block(42.7, 1.6, .2, .6, .7, .5, .9, .5)
for x, y, r in ((-6, 1.9, .7), (9.8, 2.2, .5), (10.6, 1.8, .3), (15.6, 1.7, .4), (33.4, 2.2, .55), (44.5, 2., .5), (8, -2.7, .3), (18, -2.6, .3), (28.5, -2.5, .33), (38, -2.8, .3)): p.rock(x, y, r, x * 3)
p.pyramid(8, 84, 38, 26); p.pyramid(46, 78, 40, 28); p.pyramid(-26, 90, 30, 18, 16); p.arch(27, 24, 5, 5.6, 1.6); p.arch(-6, 27, 4.4, 5, 1.5)
for x, y, h in ((18, 25, 6), (21, 26, 3.8), (38, 26, 5.5), (41, 25, 6.5)): p.column(x, y, h, .75, None, 'FarStone')
for a in ((-5.4, 3.6, 5.2, .5, 11), (8.6, 3.8, 5.4, -.6, 12), (10.9, 4.8, 4.4, .6, 13, .9), (33.2, 4.4, 5.3, .5, 14), (44, 4.0, 5.2, -.5, 15), (16, 6, 4.8, .4, 16)): p.palm(*a)
p.scatter(clear=((-3.4, .2), (12, 14.4), (35, 42.6))); p.bake(sys.argv[1], 'rest')
