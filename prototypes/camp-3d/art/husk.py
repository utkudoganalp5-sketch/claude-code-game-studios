"""A Husk: a body that sold its shadow. Gaunt, bent, wrapped in rags; the hero's bones, longer arms. Run: python husk.py <out.glb>"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from shapes import *
bpy.ops.wm.read_factory_settings(use_empty=True)
SKIN, RAG, RAG2, BAND = (lin(h) for h in ('4a4048', '3b3138', '54434a', '6f6058')); GLOW = np.array((1., .36, .08))
BONES = dict(hips=((0, 0, .86), (0, 0, 1.0), None), spine=((0, 0, 1.0), (0, 0, 1.18), 'hips'), chest=((0, 0, 1.18), (0, 0, 1.40), 'spine'), head=((0, 0, 1.40), (0, 0, 1.66), 'chest'))
for s, y in (('L', 1), ('R', -1)):
    BONES.update({'thigh' + s: ((0, .085 * y, .84), (0, .085 * y, .46), 'hips'), 'shin' + s: ((0, .085 * y, .46), (0, .085 * y, .08), 'thigh' + s),
                  'foot' + s: ((0, .085 * y, .08), (.16, .085 * y, .03), 'shin' + s), 'arm' + s: ((0, .19 * y, 1.33), (0, .23 * y, .98), 'chest'),
                  'fore' + s: ((0, .23 * y, .98), (0, .25 * y, .62), 'arm' + s), 'hand' + s: ((0, .25 * y, .62), (0, .25 * y, .5), 'fore' + s)})
ss = lambda a, b, x: float(np.clip((x - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((x - a) / (b - a), 0, 1)))
only = lambda b: (lambda p: {b: 1.})


def chain(pairs):
    def f(p):
        w = {}; left = 1.
        for b, z in pairs[:-1]:
            k = ss(z - .045, z + .045, p[2]); w[b] = left * k; left *= 1 - k
        w[pairs[-1][0]] = left; return {b: x for b, x in w.items() if x > .001}
    return f


def torso(p):
    z = p[2]
    if z > .86: return chain([('chest', 1.2), ('spine', 1.0), ('hips', 0)])(p)
    k = ss(.90, .50, z) * .7; side = ss(-.07, .07, p[1]); return {'hips': 1 - k, 'thighL': k * side, 'thighR': k * (1 - side)}


body, rags, glow = Mesh(), Mesh(), Mesh()
bones = lambda z, th: .10 * np.sin(z * 46) * np.clip((z - 1.0) / .1, 0, 1) * np.clip((1.36 - z) / .06, 0, 1)   # ribs
zs = np.linspace(1.40, .84, 40)
body.rings([(z, -.01, 0, a, b) for z, a, b in zip(zs, np.interp(zs, [.84, .95, 1.05, 1.25, 1.36, 1.40], [.085, .070, .068, .115, .085, .045]), np.interp(zs, [.84, .95, 1.05, 1.25, 1.36, 1.40], [.12, .092, .088, .15, .155, .055]))], SKIN, 28, torso, bones)
for z in np.linspace(1.0, 1.34, 7): body.ball((-.012 - np.interp(z, [1.0, 1.25, 1.34], [.07, .115, .09]), 0, z), (.018, .014, .02), SKIN * 1.2, 8, 6, torso)
for s, y in (('L', 1), ('R', -1)):
    leg = chain([('thigh' + s, .46), ('shin' + s, .09), ('foot' + s, 0)]); cy = .085 * y
    body.rings([(.88, 0, cy, .07, .068), (.7, .004, cy, .056, .052), (.52, .008, cy, .041, .039), (.46, .014, cy, .047, .043), (.40, .006, cy, .038, .036), (.28, -.012, cy, .042, .038), (.12, 0, cy, .026, .026), (.07, 0, cy, .032, .03)], SKIN, 14, leg)
    body.ball((.05, cy, .03), (.115, .045, .032), SKIN, 14, 8, only('foot' + s))
    for k in (-1, 0, 1): body.tube([(.12, cy + k * .024, .035), (.17, cy + k * .032, .03), (.205, cy + k * .036, .008)], [.015, .012, .002], BAND, 6, only('foot' + s))
    line = lambda z: float(np.interp(z, [.62, .98, 1.33], [.25, .23, .19])) * y
    arm = chain([('arm' + s, .98), ('fore' + s, .62), ('hand' + s, 0)]); zs = np.linspace(1.36, .60, 26)
    body.rings([(z, .0, line(z), r, r * .92) for z, r in zip(zs, np.interp(zs, [.60, .75, .92, .98, 1.05, 1.2, 1.32, 1.36], [.023, .031, .036, .043, .033, .040, .052, .03]))], SKIN, 14, arm)
    body.ball((0, .25 * y, .57), (.034, .022, .055), SKIN, 12, 8, only('hand' + s))
    for k in range(4):   # long fingers
        a = (k - 1.5) * .017; body.tube([(a, .25 * y, .54), (a * 1.7 + .012, .252 * y, .46), (a * 2 + .03, .25 * y, .385), (a * 2.1 + .055, .248 * y, .33)], [.012, .010, .008, .0015], SKIN * .8, 6, only('hand' + s))
    for z in np.linspace(.92, .66, 8): rags.tube([(math.cos(t) * .042, line(z) + math.sin(t) * .04, z + .012 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 13)], .0085, BAND * rng.uniform(.75, 1.1), 5, arm)
# head: a skull bound with cloth, the jaw hanging
H = np.array((.03, 0, 1.53))
def skull(d, p):
    x, y, z = d.T; p = p.copy()
    p[:, 0] -= .024 * np.exp(-(((np.abs(y) - .36) / .19) ** 2 + ((z - .05) / .17) ** 2)) * (x > 0); p[:, 1] *= 1 - .36 * np.clip(-z - .1, 0, 1); p[:, 0] += .02 * np.clip(-z - .3, 0, 1) * (x > 0); return p
body.ball(H, (.098, .078, .122), SKIN * 1.1, 36, 24, only('head'), skull)
for y in (1, -1): glow.ball(H + [.074, .029 * y, .006], (.011, .013, .010), GLOW, 10, 6, only('head'))
for k in range(5): rags.tube([H + [.101 * math.cos(t) * (1 - .1 * k) - .004, .084 * math.sin(t) * (1 - .08 * k), .035 + .02 * k + .012 * math.sin(t * 2 + k)] for t in np.linspace(0, 2 * math.pi, 24)], .013, BAND * rng.uniform(.7, 1), 6, only('head'))
body.rings([(1.46, .005, 0, .036, .036), (1.42, -.004, 0, .034, .036), (1.36, -.012, 0, .05, .06)], SKIN, 12, lambda p: {'head': .5, 'chest': .5})
# cracks where the light gets at it
def crack(path, w): glow.tube([np.array(q, float) for q in path], [.0015] + [.0055] * (len(path) - 2) + [.0015], GLOW, 5, w)
crack([(.098, .03, 1.30), (.108, .05, 1.24), (.098, .03, 1.19), (.09, .055, 1.13), (.064, .04, 1.06)], torso); crack([(.108, .05, 1.24), (.092, .09, 1.23), (.07, .115, 1.20)], torso); crack([(.09, -.05, 1.27), (.10, -.03, 1.21), (.082, -.055, 1.15)], torso)
crack([(-.122, .05, 1.28), (-.128, .02, 1.22), (-.11, .05, 1.14), (-.085, .03, 1.05)], torso)
# rags: a torn cape over the shoulders and a torn skirt
def torn(x_, ring, color, weight, n=52, cut=.5, seed=0):
    zs, rx, ry = ring; m = len(zs); g = np.zeros((m, n, 3)); th = np.arange(n) * 2 * math.pi / n
    low = 1 - cut * (.5 + .5 * np.sin(th * 5 + seed)) * (.5 + .5 * np.sin(th * 11 + 2 * seed)) - .12 * np.abs(np.sin(th * 23))
    for i in range(m):
        k = i / (m - 1); z = zs[0] + (zs[-1] - zs[0]) * k * low; f = 1 + k * (.07 * np.sin(th * 8 + seed) + .05 * np.sin(th * 15))
        g[i] = np.stack([x_ + np.interp(k, np.linspace(0, 1, m), rx) * np.cos(th) * f, np.interp(k, np.linspace(0, 1, m), ry) * np.sin(th) * f, z], 1)
    rags.grid(g[::-1], color, weight, wrap=True)
capew = lambda p: {'chest': 1 - .4 * ss(.12, .24, abs(p[1])), ('armL' if p[1] > 0 else 'armR'): .4 * ss(.12, .24, abs(p[1]))}
torn(-.01, (np.linspace(1.43, 1.0, 10), [.062, .10, .135, .15, .155, .16, .165, .17, .175, .18], [.066, .14, .205, .235, .25, .26, .265, .27, .275, .28]), RAG, capew, 52, .62, 1)
torn(-.005, (np.linspace(.98, .38, 12), np.linspace(.085, .19, 12), np.linspace(.11, .2, 12)), RAG2, torso, 52, .55, 4)
arm = bpy.data.armatures.new('Rig'); rig = bpy.data.objects.new('Rig', arm); bpy.context.scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig; bpy.ops.object.mode_set(mode='EDIT')
for n, (a, b, p) in BONES.items():
    e = arm.edit_bones.new(n); e.head, e.tail = a, b; e.parent = arm.edit_bones[p] if p else None
bpy.ops.object.mode_set(mode='OBJECT')
body.tinted(.3, 12); rags.tinted(.3, 9, 3); parts = [body.object('Body'), rags.object('Rags')]; occlude(parts, parts, 30, .22, .75)
g = glow.object('Glow'); parts.append(g); a = g.data.color_attributes['Color']   # alpha 0: shines by itself
for i in range(len(g.data.vertices)): a.data[i].color = (*GLOW, 0.)
for o in parts: o.parent = rig; m = o.modifiers.new('Rig', 'ARMATURE'); m.object = rig
save(sys.argv[1], [rig] + parts); print('husk', sum(len(o.data.polygons) for o in parts))
