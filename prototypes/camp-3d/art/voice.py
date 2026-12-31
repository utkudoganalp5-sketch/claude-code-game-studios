"""Where the sold voice waits, the wall Eli climbed, and the sleeping city. Run: python voice.py <folder>"""
from memory import *
begin()
def shape(x, y, z): k = smooth(24, 32, x) * smooth(60, 30, y); return z * (1 - k) + k * (.4 * smooth(3, 9, y) - 1.2 * smooth(10, 22, y))
p = Memory(-10., 48., shape=shape); x = -4.
while x < 21.6: w = rng.uniform(1.1, 1.9); p.block(x + w / 2, rng.uniform(-.1, .1), -.13, w * .97, 2.8, .30, rng.uniform(.8, 1.1), rng.uniform(-.02, .02), 5, .06, 0, .02); x += w
for x in (-3., 21.): p.column(x, 3.0, 4.6, .5, 0)
for x in (6.4, 13.6): p.column(x, 3.2, rng.uniform(1.0, 1.9), .5, 0)
p.house(10., 5.6, 4.6, dye='c89b3a'); p.house(2., 5.4, 4., dye='2f7f86', door=.7); p.house(18., 5.6, 4.2, dye='c0563a', door=.7)
# the shaft's wall that he climbed, with holds worn into it
for lay in range(17):
    for k in range(5):
        p.block(26.0 + k * 1.05 + (.5 if lay % 2 else 0), 2.6 + .03 * lay, .26 + lay * .52, 1.03, .8, .51, rng.uniform(.75, 1.05), 0, 3, .08, 0, .03)
for k in range(13): p.block(28.1 + (.22 if k % 2 else -.22), 2.12, .7 + k * .62, .34, .2, .12, 1.25, 0, 3, .14, 0, .01)
p.parts['Rope'].tube([(28.7, 2.12, 8.8), (28.72, 2.06, 4.5), (28.66, 2.02, .4)], .02, ROPE, 6)
# the city, asleep under the sand sky
M = p.parts['FarStone']; r = np.random.default_rng(4)
for k in range(46):
    x, y = 36 + r.uniform(-24, 26), r.uniform(26, 50); w, h = r.uniform(1.6, 3.6), r.uniform(2.5, 6.5) * (1 + .7 * math.exp(-((x - 40) / 7) ** 2)); z = -1.6
    M.box((x, y, z + h / 2), (w, w, h), STONE * r.uniform(.8, 1.1), .05, r.uniform(-.1, .1), 4, .06)
    if k % 3 == 0: M.ball((x, y, z + h), (w * .46, w * .46, w * .5), STONE * 1.05, 16, 9)
    if k % 5 == 1: M.rings([(z + h * 1.9, x, y, .02, .02), (z + h * 1.7, x, y, .42, .42), (z + h * 1.66, x, y, .30, .30), (z, x, y, .38, .38)], STONE, 14)
p.arch(40., 24., 6.5, 6.5, 2.2, z=-1.4)
for x, y, q in ((-7.6, 2.2, .6), (24.6, 2.2, .45), (33.6, 2.2, .4), (36.5, -2.7, .3), (27, -2.7, .3)): p.rock(x, y, q, x * 3)
p.palms((-7, 4.4, 5.2, .5, 91), (33.6, 4.4, 5., .5, 92), (41.6, 4.6, 5.4, -.5, 93))
p.scatter(80, 45, clear=((-4.4, 22),)); p.bake(sys.argv[1], 'voice')
