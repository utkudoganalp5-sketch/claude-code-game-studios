"""The weighing court and the well that calls. Run: python weigh.py <folder>"""
from desert import *
bpy.ops.wm.read_factory_settings(use_empty=True)
def shape(x, y, z):
    """Beyond the gate the dunes step back for the caravan's road."""
    k = smooth(21, 26, x) * smooth(27, 20, y); return z * (1 - k) + k * (.5 * smooth(3, 13, y) + .06 * np.sin(x * .9 + y))
p = Place(-10., 46., shape=shape)
x = -5.4
while x < 21.4: w = rng.uniform(1.1, 1.9); p.block(x + w / 2, rng.uniform(-.1, .1), -.13, w * .97, 2.6, .30, rng.uniform(.8, 1.1), rng.uniform(-.02, .02), 5, .06, 0, .02); x += w
for x in (-4.6, .4, 8.6, 13.4, 20.8): p.column(x, 2.8, rng.uniform(4.0, 4.8), .5, 0)
p.block(-2.1, 2.8, 5.1, 6.4, 1.3, .7, 1., 0, 9, .05); p.block(11.0, 2.8, 5.1, 6.2, 1.3, .7, .95, 0, 9, .05); p.wall(2.0, 6.6, 3.0, 3.5); p.wall(15.0, 19.4, 3.0, 3.0)
stall(p, 4.4, 2.0, '4a2a5a', 2.4); stall(p, 17.2, 2.0, '5a2a3a', 2.4)
for lay in range(6): p.block(23.2, 1.75, .3 + lay * .6, 1.25 - .04 * lay, 1.0, .6, rng.uniform(.85, 1.1), 0, 5, .08)
p.block(23.2, -1.75, .3, 1.2, 1.0, .6); p.block(23.2, .6, 3.75, 1.5, 3.4, .7, .98, 0, 8, .06); p.block(23.2, .9, 4.3, 1.1, 2.6, .45, .9, 0, 7, .08)
for lay in range(7):
    for k in range(4 - lay // 3): p.block(23.2 + rng.uniform(-.05, .05), 3.0 + k * 1.4, .25 + lay * .55, .8, 1.38, .54, rng.uniform(.75, 1.0), 0, 4, .08)
# the well
wx = 33.4
for lay in range(3):
    for k in range(12): a = (k + .5 * (lay % 2)) * math.pi / 6; p.block(wx + .95 * math.cos(a), 1.75 + .80 * math.sin(a), .13 + lay * .25, .52, .32, .245, rng.uniform(.8, 1.1), a + math.pi / 2, 3, .14, 0, .02)
p.parts['Logs'].ball((wx, 1.75, .55), (.78, .68, .03), lin('050508'), 20, 6)
for x in (wx - 1.2, wx + 1.2): p.pole(x, 1.75, 2.5, .07)
p.parts['Wood'].tube([(wx - 1.4, 1.75, 2.4), (wx, 1.75, 2.44), (wx + 1.4, 1.75, 2.4)], .065, WOOD, 9); p.parts['Rope'].tube([(wx, 1.66, 2.45), (wx + .01, 1.66, 1.5), (wx, 1.66, .5)], .016, ROPE, 6)
t = np.linspace(0, 1, 14); edge = np.stack([wx - 1.22 - .10 * t + .035 * np.sin(t * 5), 1.62 - .10 * t, 1.42 - .85 * t], 1)   # a strip torn from his scarf
p.parts['Fabric'].grid(np.stack([edge + [w * (1 - .35 * k), .02 * w, 0] for w in (-.055, 0, .055) for k in (.5,)], 1), lin('e0301c'))
p.jar(35.4, 1.6, .5, '9c5a38', 1.45)
for x, y, r in ((-8, 2, .6), (26.4, 2.0, .5), (30.0, 2.3, .4), (37.6, 2.0, .55), (28, -2.7, .3), (36, -2.7, .33), (-7, -2.7, .3)): p.rock(x, y, r, x * 3)
far_view(p, 9)
for a in ((-8.4, 4, 5.2, .5, 51), (26.8, 4.2, 5.4, .5, 52), (30.8, 4.8, 4.6, -.4, 53, .9), (38.6, 4.2, 5.2, -.6, 54)): p.palm(*a)
p.scatter(90, 50, clear=((-5.8, 24.4), (31.8, 35))); p.bake(sys.argv[1], 'weigh')
