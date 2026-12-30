"""Things of the night road that move: mirrors, the seal, the Collector, a mound, a scale's pan. Run: python props_night.py <out.glb>"""
from desert import *
bpy.ops.wm.read_factory_settings(use_empty=True)
out = []; BRASS = lin('d9a24a')
def make(name, m, tint=.25, scale=3.): m.tinted(tint, scale, len(out)); out.append(m.object(name))
m = Mesh(); m.box((0, 0, .09), (.62, .62, .2), STONE, .02, .2, 5, .15); m.tube([(0, 0, .1), (0, 0, .5), (0, 0, .78)], [.07, .045, .04], BRASS * .6, 10)
t = np.linspace(-.35, math.pi + .35, 22); m.tube(np.stack([np.zeros(22), .52 * np.cos(t), 1.36 - .52 * np.sin(t)], 1), .028, BRASS * .7, 8); make('MirrorPost', m)
# the disc faces +x; its back is hammered
m = Mesh(); th = 40; prof = [(.05, .02), (.055, .30), (.05, .44), (.02, .485), (-.03, .47), (-.055, .3), (-.06, .02)]
m.rings([(z, 0, 0, r, r) for z, r in prof], BRASS, th); v = np.array(m.v); m.v = np.c_[v[:, 2], v[:, 0], v[:, 1]].tolist()
a = np.linspace(0, 2 * math.pi, 41); m.tube(np.stack([np.full(41, .02), .47 * np.cos(a), .47 * np.sin(a)], 1), .03, BRASS * .7, 8); make('MirrorDisc', m, .2, 6)
# the seal: a stone eye on a post that drinks light
m = Mesh(); m.box((0, 0, .55), (.5, .42, 1.1), STONE * 1.05, .03, .05, 7, .1); m.tube(np.stack([.30 * np.cos(a), np.full(41, -.02), 1.38 + .30 * np.sin(a)], 1), .07, STONE * 1.2, 9); make('Seal', m)
m = Mesh(); m.ball((0, 0, 0), (.21, .06, .21), lin('9fd8ff'), 18, 10); make('SealEye', m, .1)
# the Collector: a hooded robe, taller than anyone, and a long hook
c = lin('2c2340'); m = Mesh(); H = 2.35; zs = np.array([1.0, .97, .91, .84, .76, .62, .42, .22, .0]) * H * .92; r = np.array([.04, .11, .15, .20, .27, .24, .26, .33, .42])
m.rings([(z, .10 * (z / H) ** 3 * (1 if z > 1.6 else 0), 0, q, q * .85) for z, q in zip(zs, r)], c, 34, None, lambda z, h: .13 * np.sin(h * 8 + z * 2.4) * np.clip(1.0 - z / H, 0, 1))
m.ball((.13, 0, 2.02), (.15, .11, .15), lin('0b0812'), 14, 9); m.tube([(0, .16, 1.75), (.30, .20, 1.50), (.62, .10, 1.52)], [.10, .08, .06], c, 10)
q = np.linspace(-.2, 4.0, 18); m.tube([(.66, .08, .15), (.66, .08, 1.5), (.66, .08, 2.55)] + [(.66 + .24 - .24 * math.cos(k), .08, 2.62 + .24 * math.sin(k)) for k in q], .024, lin('8c8494'), 8); make('Collector', m, .25, 4)
m = Mesh(); 
for x, y, s_ in ((.13 + .1, -.05, 1), (.13 + .1, .05, 1)): m.ball((x + .03, y, 2.04), (.018, .02, .013), lin('c9a0ff'), 8, 5)
make('CollectorEyes', m, .01)
m = Mesh(); m.ball((0, 0, -.10), (1.0, .62, .42), SANDC, 26, 14, None, lambda d, p: p * (1 + .18 * fbm(d * 2.2, 4))[:, None])
for k in range(9): m.ball((rng.uniform(-.8, .8), rng.uniform(-.5, .3), .16), (.09, .08, .07), SANDC * .8, 7, 5)
make('Mound', m)
m = Mesh(); m.rings([(-1.02, 0, 0, .33, .33), (-1.05, 0, 0, .35, .35), (-1.12, 0, 0, .24, .24), (-1.14, 0, 0, .02, .02)], BRASS * .8, 24)
for k in range(3): b = k * 2.094; m.tube([(0, 0, 0), (.33 * math.cos(b), .33 * math.sin(b), -1.03)], .012, BRASS * .5, 5)
make('Pan', m)
save(sys.argv[1], out); print({o.name: len(o.data.polygons) for o in out})
