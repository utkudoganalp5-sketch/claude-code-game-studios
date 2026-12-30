"""Things that move: the pushed stone, crust, planks, plate, gate, stairs, the merchant, camels and walkers. Run: python props.py <out.glb>"""
from desert import *
bpy.ops.wm.read_factory_settings(use_empty=True)
out = []
def make(name, m, tint=.3, scale=2.): m.tinted(tint, scale, len(out)); out.append(m.object(name))
def eye(M, c, r, ax=1):
    """The caravan's mark: an eye cut into stone, on the near side."""
    t = np.linspace(0, 2 * math.pi, 33); u = np.stack([np.cos(t), .5 * np.sin(t) * (1 - .25 * np.abs(np.cos(t)))], 1) * r; P = np.stack([u[:, 0], np.zeros(33), u[:, 1]], 1) if ax == 1 else np.stack([np.zeros(33), u[:, 0], u[:, 1]], 1)
    M.tube(P + c, .018, lin('ffd48a'), 6); M.ball(c, (r * .24, .03, r * .24) if ax == 1 else (.03, r * .24, r * .24), lin('ffd48a'), 10, 6)
m = Mesh(); m.box((0, 0, .475), (.95, 1.0, .95), STONE * 1.02, .035, 0, 9, .1); eye(m, np.array([0, -.52, .5]), .27); make('PushStone', m)
m = Mesh(); 
for i, x in enumerate((-.42, 0, .42)): m.box((x, rng.uniform(-.05, .05), -.09), (.44, 1.7 - .2 * (i == 1), .2), SANDC * rng.uniform(.8, .95), .03, rng.uniform(-.05, .05), 5, .2)
make('Crust', m, .25, 5)
m = Mesh(); m.box((0, 0, -.045), (.40, 1.5, .09), lin('ffc67a'), .012, 0, 6, .12); make('Plank', m, .3, 6)
m = Mesh(); m.box((0, 0, -.01), (1.15, 1.5, .12), STONE * 2.6, .015, 0, 7, .07); eye(m, np.array([0, -.77, .0]), .10); make('Plate', m)
m = Mesh()
for lay in range(4): m.box((0, 0, .33 + lay * .66), (.46, 2.3, .655), STONE * rng.uniform(.85, 1.05), .02, 0, 6, .07)
eye(m, np.array([-.25, -.1, 1.5]), .34, 0); make('Gate', m)
for k in range(4): m = Mesh(); m.box((0, 0, -1.0), (1.08, 2.9, 2.0), STONE * rng.uniform(.85, 1.05), .035, 0, 7, .05); make(f'Stair{k}', m)
# the merchant: a tall robe that glides, a wide hat, a lantern
def robe(M, h, colour, wide=1., at=(0, 0)):
    zs = np.array([1.0, .97, .90, .82, .74, .60, .40, .20, .0]) * h * .86; r = np.array([.05, .10, .13, .21, .23, .20, .23, .28, .34]) * wide
    M.rings([(z, at[0], at[1], q, q * .82) for z, q in zip(zs, r)], colour, 30, None, lambda z, th: .10 * np.sin(th * 9 + z * 3) * np.clip(1.1 - z / h, 0, 1)); M.ball((at[0] + .02, at[1], h * .90), (.125, .115, .16), colour * .7, 16, 12)
m = Mesh(); robe(m, 1.95, lin('3a2a52')); m.rings([(2.12, 0, 0, .02, .02), (1.98, 0, 0, .10, .10), (1.90, .0, 0, .14, .14), (1.88, 0, 0, .36, .34), (1.86, 0, 0, .37, .35), (1.86, 0, 0, .1, .1)], lin('2a1d38'), 26)
m.tube([(0, .2, 1.45), (.24, .23, 1.2), (.46, .16, 1.22)], [.07, .06, .05], lin('3a2a52'), 9); m.ball((.5, .15, 1.23), (.05, .035, .035), lin('8a6a55'), 8, 6); m.tube([(.52, .15, 1.24), (.52, .15, 1.34)], [.03, .02], lin('7ff0e0'), 8); make('Merchant', m, .2, 4)
m = Mesh(); robe(m, 1.75, lin('4a3a3e')); m.ball((.02, 0, 1.58), (.17, .16, .19), lin('8a7660'), 16, 10); m.tube([(.3, -.2, 0), (.32, -.2, 1.0), (.3, -.2, 2.1)], .022, WOOD, 6); make('Walker', m, .3, 4)
m = Mesh(); c = lin('8a6340'); m.ball((0, 0, 1.45), (.82, .36, .42), c, 22, 14, None, lambda d, q: q + np.c_[np.zeros(len(d)), np.zeros(len(d)), .34 * np.exp(-(d[:, 0] / .28) ** 2) * np.clip(d[:, 2], 0, 1)])
m.tube([(.68, 0, 1.45), (.98, 0, 1.42), (1.15, 0, 1.72), (1.22, 0, 2.05)], [.2, .15, .11, .10], c, 12); m.ball((1.36, 0, 2.10), (.24, .10, .11), c, 14, 9); m.tube([(-.78, 0, 1.55), (-.95, 0, 1.1)], [.04, .02], c * .7, 6)
for x, y, k in ((.5, .2, .1), (.42, -.2, -.12), (-.5, .2, -.1), (-.58, -.2, .14)): m.tube([(x, y, 1.35), (x + k, y, .78), (x + k * 1.6, y, .06)], [.13, .075, .06], c * .9, 8); m.ball((x + k * 1.6 + .03, y, .05), (.11, .08, .05), c * .6, 8, 5)
m.box((0, 0, 1.75), (.9, .95, .10), lin('8c2f2a'), .02, 0, 6, .2)
for y in (-.46, .46): m.ball((-.05, y, 1.35), (.38, .20, .32), lin('6a4a7a'), 12, 8)
make('Camel', m, .3, 3)
for o in out: o.location = (0, 0, 0)
col = lambda o: o.data.color_attributes['Color']
occlude(out[:5], [], 1) if False else None
save(sys.argv[1], out); print({o.name: len(o.data.polygons) for o in out})
