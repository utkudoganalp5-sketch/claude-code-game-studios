"""The road by night: wheel tracks, the first mirror and the gorge. Run: python road.py <folder>"""
from desert import *
bpy.ops.wm.read_factory_settings(use_empty=True)
p = Place(-10., 40., gaps=((19.0, 25.8),))
cart(p, -4.6, 2.2); p.jar(-3.0, 1.7, .5, '9c5a38', 1.45); p.jar(-6.2, 1.6, .42, 'b8794a')
p.wall(5.6, 8.4, 2.6, 3.0); p.column(9.6, 2.7, 3.6, .4, 0); p.column(12.6, 2.9, 2.2, .4, 0)
for k in range(5): q = np.linspace(0, 1, 16); xx = 2.3 + k * .62; p.parts['Stone'].tube(np.stack([xx + .5 * np.sin(q * 2.2), 3.2 + 1.4 * np.sin(q * 3.0) - .9, 3.2 * (1 - .12 * abs(k - 2)) * np.sin(q * 1.75)], 1), np.linspace(.12, .035, 16), lin('cdb592'), 8)
for x, s_ in ((19.0, -1), (25.8, 1)): p.cliff(x, s_)
for x in (18.55, 26.25):
    for y in (-.75, .75): p.pole(x, y, 1.3, .075)
for y in (-.75, .75):
    for a, b in ((18.55, 20.2), (26.25, 24.8)): p.parts['Rope'].tube([(a, y, 1.15), ((a + b) / 2, y, .62), (b, y, -.9), (b, y, -1.9)], .022, ROPE, 6)
p.column(29.4, 2.8, 4.2, .42, 0); p.column(33.0, 2.8, 4.2, .42, 0); p.block(31.2, 2.8, 4.75, 4.6, 1.1, .6, .95, 0, 7, .07); p.wall(34.4, 37.2, 2.7, 2.5)
p.pole(28.0, 2.0, 4.2); p.sheet(28.75, 2.0, 1.4, .1, 3.9, '4a3a86', [(0, 0, 4.1), (0, 1, 4.1), (0, .5, 4.1)], 1.0, 20, 4, 0., 40)
for x, y, r in ((-8, 2, .6), (4.6, 2.0, .5), (11.2, 2.0, .45), (15.0, 1.9, .5), (15.7, 2.2, .3), (27.2, -2.6, .33), (6.5, -2.7, .3), (-2, -2.6, .28), (35.5, -2.6, .35)): p.rock(x, y, r, x * 3)
far_view(p, 3)
for a in ((-1.2, 3.8, 5.2, .5, 21), (.6, 5.0, 4.4, -.5, 22, .9), (14.0, 3.8, 5.4, .6, 23), (27.6, 4.4, 5.0, .6, 24), (38.4, 4.2, 5.2, -.6, 25)): p.palm(*a)
p.scatter(clear=((-7, -2.4), (17.8, 27))); p.bake(sys.argv[1], 'road')
