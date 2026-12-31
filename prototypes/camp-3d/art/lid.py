"""A stone for the memory and a ledge for now, half a bridge and half a crust, and the lid that broke. Run: python lid.py <folder>"""
from memory import *
begin(); p = Memory(-10., 56., gaps=((20., 24.2), (25.8, 30.2), (40., 46.4)))
p.terrace(8.8, 13.8, 2.0); p.terrace(13.8, 14.8, 1.0); p.garden_wall(11.2, 11.85, 4.6, 2.0)
p.column(9.4, 3.0, 3.6, .42, 0); p.column(13.6, 3.0, 2.6, .42, 0)
p.house(-3.6, dye='2f7f86', door=.7); p.house(17.4, dye='c89b3a'); p.house(34.6, dye='c0563a', w=4.6)
p.planks(20., 24.2)
for x, s_ in ((20., -1), (24.2, 1), (25.8, -1), (30.2, 1), (40., -1), (46.4, 1)): p.cliff(x, s_)
# the well's old lid, broken inward
def ring(q):
    for lay in range(2):
        for k in range(12): a = (k + .5 * (lay % 2)) * math.pi / 6; p.block(34.4 + .95 * math.cos(a), 1.75 + .72 * math.sin(a), .12 + lay * .24, .5, .30, .235, rng.uniform(.8, 1.1), a + math.pi / 2, 3, .14, 0, .02)
ring(0); p.parts['Logs'].ball((34.4, 1.75, .40), (.76, .58, .03), lin('050508'), 20, 6)
for k, (dx, w, t) in enumerate(((-.62, .55, .5), (-.35, .4, .8), (.62, .6, -.45), (.4, .4, -.9))): p.parts['Wood'].box((34.4 + dx, 1.7 + .12 * k - .2, .44), (w, .26, .05), WOOD * 1.6, .01, .05, 4, .1, t)
for k in range(3): p.parts['Wood'].box((33.0 + k * .5, 1.05 - .1 * k, .06), (.6, .2, .05), WOOD * 1.5, .01, .5 * k, 3, .1, .06)
p.now(lambda: (p.jar(-1.0, 1.6, .5, '9c5a38', 1.45), p.jar(49.4, 1.6, .5, '5f8fa8', 1.45))); p.then(lambda: (p.jar(-.6, 1.7, .6, '9c5a38'), p.jar(37.8, 1.8, .7, '5f8fa8')))
for x, y, r in ((-8.2, 2.2, .6), (6.4, -2.7, .3), (25.0, 2.2, .45), (31.4, 2.4, .4), (38.8, 2.5, .4), (50, 2.2, .5), (33, -2.7, .3)): p.rock(x, y, r, x * 3)
well_walls(p, 8); p.palms((-7, 4.2, 5.2, .5, 81), (6.4, 4.6, 5.2, .4, 82), (31.2, 5.2, 5.4, -.4, 83), (48.6, 4.4, 5.2, -.5, 84))
p.scatter(90, 50); p.bake(sys.argv[1], 'lid')
