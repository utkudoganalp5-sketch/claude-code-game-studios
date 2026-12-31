"""The bottom of the first well: the post they counted at, the first bell, two bridges and a wall. Run: python bottom.py <folder>"""
from memory import *
begin(); p = Memory(-10., 46., gaps=((13., 19.5), (31., 37.)))
p.pole(-.9, 1.5, 1.7, .08)
p.then(lambda: (p.jar(2.3, 1.35, .85, '5f8fa8'), p.jar(3.0, 1.9, .6, '9c5a38'), p.jar(20.4, 1.6, .55, '7a5c9c')))
p.now(lambda: (p.jar(2.5, 1.35, .5, '9c5a38', 1.45),))
p.house(6.2, dye='2f7f86'); p.house(23.0, dye='c0563a', door=.75, w=4.6); p.house(41.6, dye='c89b3a')
p.planks(13., 19.5); p.planks(31., 37.); p.garden_wall(27.1, 27.75, 2.9)
for x, s_ in ((13., -1), (19.5, 1), (31., -1), (37., 1)): p.cliff(x, s_)
for x, y, r in ((-7.4, 2.2, .7), (-4.9, 2.6, .45), (10.8, 2.3, .4), (21, -2.7, .3), (4.5, -2.7, .3), (39, -2.6, .33), (30, 2.4, .35)): p.rock(x, y, r, x * 3)
well_walls(p, 3); p.palms((-6.4, 4.2, 5.2, .5, 61), (10.4, 4.6, 5.4, -.5, 62), (29.4, 4.4, 5., .5, 63), (38.8, 5., 5.2, -.4, 64, .9))
p.scatter(90, 50); p.bake(sys.argv[1], 'bottom')
