"""The shutter he held for the others, and the square before the storm. Run: python windgate.py <folder>"""
from city import *
begin(); p = City(-10., 42.)
p.roofline(8.6, 15.4, 3.2)
p.block(16.1, .5, 1.05, 1.3, 3.2, 2.1, .95, 0, 6, .07); p.solids.append([15.4, 0, 16.7, 2.1]); p.block(17.3, .5, .5, 1.2, 3.0, 1.0, .9, 0, 6, .07); p.solids.append([16.7, 0, 17.9, 1.0])
for a in ((-5.4, 4.0, 4.2, 2.6, 2.9, .9, '4f7a78', .3), (.8, 4.1, 4.4, 2.6, 3.0, .8, '8c6a3a', .7), (22.6, 4.1, 4.6, 2.6, 3.0, .7, '8c5a3a', .3), (36.4, 4.2, 4.2, 2.6, 2.9, 1., '7a4a66', .6)): p.buried(*a)
p.dome(10.4, 4.6, 3.6, 1.3); p.tower(13.6, 5.4, 7.4, 1.7); p.tower(-8.4, 5.6, 6, 1.6); p.tower(19.6, 5.4, 9., 1.8); p.dome(36.4, 4.5, 3.1, 1.1)
p.arch(29.6, 3.0, 3.6, 3.6, 1.1, 'Stone', 0); p.column(26.2, 3.0, 3., .42, 0); p.column(33.0, 3.0, 2., .42, 0); stall(p, 26.0, 4.6, '8c2f4a')
for x, y, h, c, t in ((-2.4, 2.0, .6, '9c5a38', 0), (3.6, 2.1, .5, '5f8fa8', 0), (20.4, 2.0, .6, 'b8794a', 1.45), (31.6, 2.0, .7, '7a5c9c', 1.45)): p.jar(x, y, h, c, t)
for x, y, r in ((3, -2.7, .3), (21.6, -2.6, .3), (34, -2.7, .32)): p.rock(x, y, r, x * 3)
SCENE('windgate', p, 44)
