"""The street that remembers its people, and the cistern with the raft. Run: python street.py <folder>"""
from memory import *
begin(); p = Memory(-10., 50., gaps=((30., 35.),))
p.heap(3.0, 5.2, 3.4); p.eras.append([3.1, 0, 5.1, 6., 0]); p.heap(19.8, 22.0, 3.4); p.eras.append([19.9, 0, 21.9, 6., 0])
p.house(-4.6, dye='c89b3a'); p.house(7.6, dye='2f7f86', door=.7); p.house(12.6, dye='c0563a', w=4.4); p.house(17.6, dye='7a5c9c', door=.7, w=3.8); p.house(24.6, dye='c0392b', w=4.4)
p.then(lambda: (stall(p, 1.0, 2.5, '2f7f86', 2.4), p.jar(10.2, 1.7, .6, '9c5a38'), p.jar(15.2, 1.7, .5, '5f8fa8'), p.jar(22.2, 1.6, .7, 'b8794a')))
p.now(lambda: (p.jar(10.4, 1.7, .5, '9c5a38', 1.45), p.jar(26.9, 1.6, .5, '7a5c9c', 1.45)))
# the cistern: worked stone all the way down, and the high bank beyond it
for x, s_ in ((30., -1), (35., 1)): p.cliff(x, s_, 6.)
for lay in range(9): 
    for k in range(5): p.block(30.5 + k * 1.0, 2.7, -.35 - lay * .6, .98, .5, .59, rng.uniform(.65, .9), 0, 3, .08)
p.terrace(35.0, 50., 3.2)
p.column(36.4, 3.0, 3.0, .42, 3.1); p.column(39.6, 3.0, 2.0, .42, 3.1); p.block(38.0, 3.0, 6.5, 4.4, 1.1, .55, 1., 0, 7, .06); 
for x, y, r in ((-7.8, 2.2, .6), (2.0, -2.7, .3), (13.5, -2.7, .3), (28.4, 2.6, .4), (24, -2.6, .3)): p.rock(x, y, r, x * 3)
well_walls(p, 5); p.palms((-8.4, 4.4, 5.2, .5, 71), (10.2, 5.4, 5.4, .4, 72), (20.8, 5.2, 5.2, -.5, 73), (28.2, 4.6, 5., .5, 74, .9))
p.scatter(80, 45); p.bake(sys.argv[1], 'street')
