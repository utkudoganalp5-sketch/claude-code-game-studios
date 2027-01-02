"""The street of the wind: barred doors, and low walls to hide behind. Run: python gale.py <folder>"""
from city import *
begin(); p = City(-10., 40.)
for a in ((-5.2, 3.9, 4.2, 2.6, 2.9, .9, '7a4a66', .25), (.6, 3.3, 4.4, 2.6, 3.0, .25, '8c5a3a', .45), (6.4, 4.2, 4., 2.6, 2.9, 1.1, '4a5a86', .3), (14.9, 4.0, 4.2, 2.6, 2.9, .8, '8c3f4a', .7), (20.4, 4.3, 4.4, 2.6, 3.1, 1.2, '4f7a78', .3), (26.0, 4.0, 4.2, 2.6, 2.9, .9, '8c6a3a', .6), (34.5, 4.1, 4.6, 2.6, 3.0, .9, '6a4a7a', .3)): p.buried(*a)
p.dome(-5.2, 4.2, 3.2, 1.1); p.dome(20.4, 4.6, 3.1, 1.2); p.tower(10.9, 5.6, 7.6, 1.7); p.tower(30.4, 5.4, 9.2, 1.8); p.tower(-8.6, 6, 6, 1.6)
# the bar across the door he could not open any more
p.parts['Wood'].box((.55, 1.9, 1.0), (1.3, .12, .16), WOOD * 1.5, .01, .05, 4, .1)
for x in (12.5, 18., 23.5, 29.): p.low_wall(x)
for x, y, h, c, t in ((-2.6, 2.0, .6, '9c5a38', 0), (3.3, 2.1, .5, '5f8fa8', 1.45), (16.6, 2.0, .6, 'b8794a', 1.45), (32.4, 2.0, .7, '7a5c9c', 0)): p.jar(x, y, h, c, t)
for x in (9.4, 32.0): p.pole(x, 2.5, 3.6)
for x, y, r in ((9, -2.7, .3), (21, -2.6, .3), (36.6, 2.1, .5), (-7.6, 2.3, .5)): p.rock(x, y, r, x * 3)
SCENE('gale', p, 41)
