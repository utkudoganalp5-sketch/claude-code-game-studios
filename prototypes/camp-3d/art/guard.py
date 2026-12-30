"""The one who waits, the crust and the hall of the Digger. Run: python guard.py <folder>"""
from desert import *
bpy.ops.wm.read_factory_settings(use_empty=True)
p = Place(-10., 48., gaps=((17.2, 21.6),))
p.wall(-4.8, -2.4, 2.6, 2.5); p.column(5.6, 2.6, 4.0, .42, 0); p.column(9.4, 2.6, 4.0, .42, 0); p.block(7.5, 2.6, 4.5, 5.0, 1.2, .6, .98, 0, 8, .06); p.block(7.5, 2.7, 5.05, 3.4, 1.0, .5, .9, 0, 7, .08)
p.pole(12.4, 1.9, 4.2); p.sheet(13.15, 1.9, 1.4, .1, 3.9, '4a3a86', [(0, 0, 4.1), (0, 1, 4.1), (0, .5, 4.1)], 1.0, 20, 4, 0., 40)
for x, s_ in ((17.2, -1), (21.6, 1)): p.cliff(x, s_)
# the hall: ribs of something that did not get out
for x, y in ((25.6, 3.0), (30.4, 3.1), (35.2, 3.0)):
    for k in range(6): q = np.linspace(0, 1, 16); c = 1 - .10 * abs(k - 2.5); xx = x - 1.6 + k * .62; p.parts['Stone'].tube(np.stack([xx + .5 * np.sin(q * 2.2), y + 1.4 * np.sin(q * 3.0) - .9, 3.9 * c * np.sin(q * 1.75)], 1), np.linspace(.13, .035, 16), lin('cdb592'), 8)
p.column(28.0, 2.6, 2.4, .4, 0); p.column(32.8, 2.6, 3.4, .4, 0)
GATE = (40.4, 41.3, .82, 2.5); p.solids.append([GATE[0], GATE[2], GATE[1], GATE[3]])
p.block(40.85, -.55, 1.23, .92, 2.7, .82, .98, .02, 7, .1, 0, .05); p.block(40.82, -.6, 2.05, .84, 2.5, .84, .86, -.04, 7, .1, 0, .05); p.block(40.85, 1.35, .35, 1.0, .9, .95, .9, .1, 6, .1); p.wall(42.2, 44.4, 2.6, 2.5)
for x, y, r in ((-8, 2, .6), (2.4, 2.1, .5), (14.8, 2.0, .5), (23.0, 2.0, .45), (38.4, 2.0, .5), (46.4, 2.1, .5), (9, -2.7, .3), (28, -2.8, .3), (36, -2.7, .33)): p.rock(x, y, r, x * 3)
far_view(p, 7)
for a in ((-6.4, 4, 5.2, .5, 41), (1.4, 4.4, 5.2, -.5, 42), (15.6, 4.2, 5.4, .6, 43), (38.6, 4.4, 5.2, -.5, 44), (46.6, 4.2, 5.0, -.5, 45)): p.palm(*a)
p.scatter(clear=((16.4, 22.4), (39.6, 42))); p.bake(sys.argv[1], 'guard')
