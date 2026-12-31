"""The first well's things that move: a bell, its frame, a raft, a heap of rubble. Run: python props_well.py <out.glb>"""
from memory import *
begin(); out = []; BR = lin('c98a3c')
def make(name, m, tint=.25, scale=3.): m.tinted(tint, scale, len(out)); out.append(m.object(name))
m = Mesh()
for sg in (-1, 1):
    m.tube([(sg * .62, .0, -.1), (sg * .55, 0, 1.2), (sg * .50, 0, 2.38)], [.075, .065, .055], WOOD * 1.1, 9); m.tube([(sg * .60, 0, .5), (sg * .82, 0, -.05)], .045, WOOD, 7)
m.tube([(-.74, 0, 2.34), (0, 0, 2.40), (.74, 0, 2.34)], .07, WOOD * 1.1, 9); m.tube([(-.52, 0, 2.0), (-.25, 0, 2.36)], .035, WOOD, 6); m.tube([(.52, 0, 2.0), (.25, 0, 2.36)], .035, WOOD, 6); make('BellFrame', m)
prof = [(0, .03), (-.02, .09), (-.05, .14), (-.13, .185), (-.30, .215), (-.46, .25), (-.58, .32), (-.64, .37), (-.67, .375), (-.67, .34), (-.60, .29), (-.45, .22), (-.2, .17), (-.1, .05)]
m = Mesh(); m.rings([(z - .12, 0, 0, q, q) for z, q in prof], BR, 32, caps=False); m.tube([(0, 0, 0), (0, 0, -.14)], .035, INK, 7)
for z, q in ((-.40, .213), (-.72, .335)): a = np.linspace(0, 2 * math.pi, 33); m.tube(np.stack([q * np.cos(a), q * np.sin(a), np.full(33, z)], 1), .013, BR * .6, 5)
m.tube([(0, 0, -.2), (0, 0, -.78)], .016, INK, 5); m.ball((0, 0, -.82), (.06, .06, .07), INK, 10, 7); make('Bell', m, .3, 6)
m = Mesh()
for k in range(9): m.tube([(-2.05, -.95 + k * .24, -.12), (0, -.95 + k * .24 + rng.uniform(-.02, .02), -.12), (2.05, -.95 + k * .24, -.12)], .118, WOOD * rng.uniform(1.2, 1.7), 9)
for x in (-1.5, 0, 1.5): m.tube([(x, -1.1, -.02), (x, 0, .0), (x, 1.1, -.02)], .05, ROPE * .8, 7)
make('Raft', m)
q = Memory(-5., 5.); q.heap(-1.0, 1.0, 3.2, 'Stone'); make('Heap', q.parts['Stone'], .3, 1.5)
save(sys.argv[1], out); print({o.name: len(o.data.polygons) for o in out})
