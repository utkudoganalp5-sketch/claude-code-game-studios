"""The merchant's table, the line that never went home, and the square with something under it. Run: python line.py <folder>"""
from city import *
begin(); p = City(-10., 50.)
stall(p, 2.2, 2.6, '3a2a62', 2.8)
W = p.parts['Wood']; W.box((1.55, 1.15, .78), (1.1, .6, .08), WOOD * 1.4, .01, 0, 4, .1)
for dx in (-.45, .45): W.box((1.55 + dx, 1.15, .38), (.09, .5, .76), WOOD, .01, 0, 3, .1)
p.jar(1.4, 1.15, .3, '7a5c9c'); v = np.array(p.parts['Goods'].v); v[(abs(v[:, 0] - 1.4) < .2) & (abs(v[:, 1] - 1.15) < .2), 2] += .82; p.parts['Goods'].v = v.tolist()
for a in ((-5.6, 4.0, 4.2, 2.6, 2.9, .9, '8c5a3a', .3), (8.4, 4.0, 4.6, 2.6, 3.0, .7, '7a4a66', .7), (14.6, 4.2, 4.2, 2.6, 2.9, 1.1, '4a5a86', .3), (20.8, 4.0, 4.4, 2.6, 2.9, .8, '8c3f4a', .6), (27.4, 4.3, 4.2, 2.6, 3.1, 1.2, '4f7a78', .3), (44.6, 4.1, 4.4, 2.6, 3.0, .9, '8c6a3a', .4)): p.buried(*a)
p.dome(8.4, 4.4, 3.5, 1.2); p.dome(27.4, 4.6, 3.1, 1.1); p.tower(11.6, 6, 8.4, 1.7); p.tower(24.3, 5.8, 6.8, 1.6); p.tower(40.6, 5.6, 9., 1.8)
# a dry fountain and its columns on the square
for x in (31.6, 34.2, 36.8, 39.0): p.column(x, 3.0, rng.uniform(1.6, 3.6), .4, 0)
a = np.linspace(0, 2 * math.pi, 15)[:-1]
for t in a: p.block(35.4 + 1.5 * math.cos(t), 5.2 + 1.2 * math.sin(t), .5, .7, .4, .6, rng.uniform(.85, 1.1), t + 1.57, 3, .12)
p.low_gate(46.0)
for x, y, h, c, t in ((-2.8, 2.0, .6, '9c5a38', 1.45), (5.2, 2.0, .7, 'b8794a', 0), (17.8, 2.0, .6, '5f8fa8', 0), (23.6, 2.0, .5, '7a5c9c', 1.45), (42.0, 2.0, .6, '9c5a38', 0)): p.jar(x, y, h, c, t)
for x, y, r in ((7, -2.7, .3), (19, -2.6, .3), (29.4, 2.2, .5), (33, -2.7, .32), (-7.8, 2.4, .5)): p.rock(x, y, r, x * 3)
SCENE('line', p, 42)
