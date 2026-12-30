"""The Shadow Market: pillars to hide behind, stalls full of jars, the scales, mirrors and a seal. Run: python market.py <folder>"""
from desert import *
bpy.ops.wm.read_factory_settings(use_empty=True)
p = Place(-10., 52.)
for x in (0.8, 5.2, 9.6, 14.0): # the dark between the lights
    p.column(x - .9, 2.4, 3.8, .42, 0); p.column(x + .9, 2.4, rng.uniform(2.2, 3.8), .42, 0)
    p.block(x, 2.4, 4.3, 3.0, 1.1, .55, rng.uniform(.85, 1.05), 0, 6, .07)
stall(p, 18.6, 2.3, '8c2f4a'); stall(p, 22.4, 2.5, '2f5a86', 3.0); stall(p, 26.4, 2.3, '7a4a2a')
p.jar(20.6, 1.5, .5, '7a5c9c'); p.jar(24.6, 1.4, .42, '5f8fa8', 1.45); p.jar(28.4, 1.5, .5, '9c5a38')
# the great scales
W = p.parts['Wood']; sx, sy = 30.6, 1.9; BR = lin('d9a24a'); p.block(sx, sy, .15, 1.5, 1.0, .3, 1.0, 0, 5, .1)
W.tube([(sx, sy, .2), (sx, sy, 1.6), (sx, sy, 3.1)], [.10, .07, .06], BR * .5, 10); W.tube([(sx - 1.5, sy, 2.75), (sx, sy, 2.98), (sx + 1.5, sy, 3.2)], [.035, .06, .035], BR * .6, 8)
for e, z in ((-1.5, 2.75), (1.5, 3.2)):
    b = .42 if e < 0 else 1.5; W.rings([(b + .03, sx + e, sy, .50, .42), (b, sx + e, sy, .52, .44), (b - .1, sx + e, sy, .34, .28), (b - .12, sx + e, sy, .03, .03)], BR * .7, 26)
    for k in range(3): a = k * 2.094 + .5; W.tube([(sx + e, sy, z), (sx + e + .48 * math.cos(a), sy + .40 * math.sin(a), b + .03)], .014, BR * .4, 5)
p.wall(33.4, 36.0, 2.8, 3.5); p.arch(39.4, 3.4, 3.4, 3.2, 1.0, 'Stone', 0)
# the gateway
for lay in range(6): p.block(46.2, 1.75, .3 + lay * .6, 1.25 - .04 * lay, 1.0, .6, rng.uniform(.85, 1.1), 0, 5, .08); p.block(46.2, -1.75, .3 + lay * .6, 1.2, 1.0, .6, rng.uniform(.85, 1.1), 0, 5, .08) if lay < 1 else None
p.block(46.2, .6, 3.75, 1.5, 3.4, .7, .98, 0, 8, .06); p.block(46.2, .9, 4.3, 1.1, 2.6, .45, .9, 0, 7, .08)
for lay in range(7):
    for k in range(4 - lay // 3): p.block(46.2 + rng.uniform(-.05, .05), 3.0 + k * 1.4, .25 + lay * .55, .8, 1.38, .54, rng.uniform(.75, 1.0), 0, 4, .08)
for x, y, r in ((-7, 2, .6), (-3.4, 2.4, .7), (32.4, -2.6, .33), (42.4, 2.2, .5), (49.5, 2., .5), (12, -2.8, .3), (3, -2.7, .3), (24, -2.7, .3)): p.rock(x, y, r, x * 3)
far_view(p, 5)
for a in ((-5.2, 3.8, 5.2, .5, 31), (16.4, 4.6, 5.0, -.5, 32), (33, 4.6, 5.2, .5, 33), (42.6, 4.4, 5.4, .5, 34), (50.5, 4.2, 5.0, -.5, 35)): p.palm(*a)
p.scatter(clear=((17, 32.5), (45, 47.4))); p.bake(sys.argv[1], 'market')
