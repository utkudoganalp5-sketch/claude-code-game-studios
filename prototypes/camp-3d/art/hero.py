"""The hero: hooded coat, scarf, satchel, wrapped legs; 1.62 m, faces +x. Run: python hero.py <out.glb>"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from shapes import *
bpy.ops.wm.read_factory_settings(use_empty=True)
COAT, DARK, SKIN, TEAL, WRAP, LEATHER, INNER = (lin(h) for h in ('5b4a4c', '3a3036', 'a8714f', '1fa98c', '8a7660', '6b4327', '1a1420'))
BONES = dict(hips=((0, 0, .86), (0, 0, 1.0), None), spine=((0, 0, 1.0), (0, 0, 1.18), 'hips'), chest=((0, 0, 1.18), (0, 0, 1.36), 'spine'),
             head=((0, 0, 1.36), (0, 0, 1.62), 'chest'))
for s, y in (('L', 1), ('R', -1)):
    BONES.update({'thigh' + s: ((0, .085 * y, .84), (0, .085 * y, .46), 'hips'), 'shin' + s: ((0, .085 * y, .46), (0, .085 * y, .08), 'thigh' + s),
                  'foot' + s: ((0, .085 * y, .08), (.16, .085 * y, .03), 'shin' + s), 'arm' + s: ((0, .175 * y, 1.29), (0, .215 * y, 1.02), 'chest'),
                  'fore' + s: ((0, .215 * y, 1.02), (0, .23 * y, .77), 'arm' + s), 'hand' + s: ((0, .23 * y, .77), (0, .23 * y, .68), 'fore' + s)})
ss = lambda a, b, x: float(np.clip((x - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((x - a) / (b - a), 0, 1)))


def chain(pairs):
    """Weights down a limb: [(bone, z below which the next takes over)]."""
    def f(p):
        w = {}; left = 1.
        for b, z in pairs[:-1]:
            k = ss(z - .045, z + .045, p[2]); w[b] = left * k; left *= 1 - k
        w[pairs[-1][0]] = left; return {b: x for b, x in w.items() if x > .001}
    return f


def torso(p):
    z = p[2]
    if z > .86: return chain([('chest', 1.2), ('spine', 1.0), ('hips', 0)])(p)
    k = ss(.90, .50, z) * .62; side = ss(-.07, .07, p[1]); front = np.clip(p[0] / .16, -1, 1)
    return {'hips': 1 - k, 'thighL': k * side, 'thighR': k * (1 - side)}


body = Mesh(); cl = Mesh()
only = lambda b: (lambda p: {b: 1.})
for s, y in (('L', 1), ('R', -1)):
    leg = chain([('thigh' + s, .46), ('shin' + s, .09), ('foot' + s, 0)]); cy = .085 * y
    rows = [(.88, 0, cy, .085, .08), (.70, .005, cy, .078, .072), (.55, .008, cy, .062, .058), (.46, .012, cy, .056, .052)]
    body.rings(rows + [(.43, .008, cy, .054, .05)], DARK, 16, leg)
    wrap = [(z, -.012 + .014 * (z - .08) / .4, cy, r + .0045 * (i % 2), r * .96 + .0045 * (i % 2)) for i, (z, r) in
            enumerate(zip(np.linspace(.45, .085, 24), np.interp(np.linspace(.45, .085, 24), [.08, .2, .34, .45], [.036, .042, .056, .051])))]
    body.rings(wrap, WRAP, 16, leg)
    foot = [(-.07, .05, .012), (-.055, .055, .036), (0, .058, .044), (.06, .045, .046), (.12, .034, .048), (.16, .026, .042), (.185, .02, .022)]
    pts = []
    for x, h, r in foot:
        th = np.arange(14) * 2 * math.pi / 14; z = np.sin(th) * h * .9 + h * .9
        pts.append(np.stack([np.full(14, x), cy + np.cos(th) * r * 1.02, np.maximum(z, 0.003)], 1))
    body.grid(np.array(pts), LEATHER, only('foot' + s), wrap=True, caps=True)
    arm = chain([('arm' + s, 1.02), ('fore' + s, .78), ('hand' + s, 0)])
    line = lambda z: float(np.interp(z, [.77, 1.02, 1.29, 1.34], [.23, .215, .175, .13])) * y
    zs = np.linspace(1.335, .80, 16)
    cl.rings([(z, .004, line(z), r, r * .95) for z, r in zip(zs, np.interp(zs, [.80, .86, 1.02, 1.2, 1.31, 1.335], [.062, .056, .050, .053, .055, .035]))], COAT, 16, arm,
             folds=lambda z, th: .06 * np.sin(z * 70 + th * 2) * (1 if z < 1.1 else .4))
    body.rings([(z, .0, line(z), r, r) for z, r in ((.83, .034), (.79, .031), (.765, .029))], WRAP, 12, arm)
    body.ball((.008, .23 * y, .715), (.036, .024, .052), SKIN, 12, 8, only('hand' + s))
    body.tube([(.02, .225 * y, .745), (.045, .22 * y, .72), (.05, .222 * y, .69)], [.013, .012, .009], SKIN, 8, only('hand' + s))
# coat: narrow at the belt, wide and folded at the hem
def folds(z, th):
    k = np.clip((.92 - z) / .5, 0, 1); return k * (.085 * np.sin(th * 7 + 1.3 * np.sin(z * 6)) + .035 * np.sin(th * 15 + 2))
zs = np.r_[np.linspace(1.375, .95, 13), np.linspace(.93, .40, 19)]
rx = np.interp(zs, [.40, .6, .8, .92, 1.05, 1.2, 1.31, 1.375], [.245, .205, .158, .118, .125, .132, .105, .06])
ry = np.interp(zs, [.40, .6, .8, .92, 1.05, 1.2, 1.31, 1.375], [.235, .215, .18, .142, .152, .175, .172, .07])
hem = Mesh(); cl.rings([(z, .004 - .02 * max(0, .9 - z), 0, a, b) for z, a, b in zip(zs, rx, ry)], COAT, 56, torso, folds, caps=False)
cl.rings([(z, 0, 0, a * .96, b * .96) for z, a, b in zip(zs[::-1][:16], rx[::-1][:16], ry[::-1][:16])], INNER, 56, torso, folds, caps=False)
# shoulder cape
capew = lambda p: {'chest': 1 - .45 * ss(.12, .24, abs(p[1])) * ss(1.3, 1.14, p[2]), ('armL' if p[1] > 0 else 'armR'): .45 * ss(.12, .24, abs(p[1])) * ss(1.3, 1.14, p[2])}
zs = np.linspace(1.40, 1.12, 12)
cl.rings([(z, .002, 0, a, b) for z, a, b in zip(zs, np.interp(zs, [1.12, 1.28, 1.34, 1.40], [.205, .178, .138, .072]), np.interp(zs, [1.12, 1.24, 1.32, 1.40], [.312, .292, .222, .080]))],
         lin('77625f'), 48, capew, lambda z, th: np.clip((1.33 - z) / .2, 0, 1) * (.05 * np.sin(th * 9) + .06 * np.cos(th * 2)), caps=False)
# belt, satchel, strap
body.rings([(.945, 0, 0, .132, .155), (.94, 0, 0, .137, .16), (.895, 0, 0, .138, .162), (.89, 0, 0, .132, .156)], LEATHER, 32, torso, caps=False)
bag = Mesh().box((-.03, -.205, .80), (.19, .085, .17), LEATHER, .004, 0, 5, .2).box((-.03, -.225, .85), (.2, .07, .09), LEATHER * .8, .003, 0, 5, .2).ball((-.03, -.262, .825), .012, lin('c89a4a'), 8, 6)
body.add(bag.v, bag.f, np.array(bag.c), only('hips'))
a = np.linspace(0, 1, 18); strap = np.stack([.15 * np.sin(a * math.pi) , np.interp(a, [0, .8, 1], [-.185, .12, .13]), np.interp(a, [0, .8, 1], [.88, 1.33, 1.355])], 1)
for sg in (1, -1): body.tube(strap * [sg, 1, 1], .013, LEATHER, 6, torso, .5)
# head: face within the hood
H = np.array((.012, 0, 1.485))
def face(d, p):
    x, y, z = d.T; p = p.copy()
    p[:, 0] += .016 * np.exp(-((y / .22) ** 2 + ((z + .12) / .22) ** 2)) * (x > 0) * 1.6   # nose
    p[:, 0] -= .010 * np.exp(-(((np.abs(y) - .36) / .16) ** 2 + ((z - .1) / .12) ** 2)) * (x > 0)   # eye hollows
    p[:, 0] += .006 * np.exp(-((y / .5) ** 2 + ((z - .27) / .1) ** 2)) * (x > 0)   # brow
    p[:, 1] *= 1 - .28 * np.clip(-z - .2, 0, 1); p[:, 0] += .012 * np.clip(-z - .5, 0, 1) * (x > 0); return p
body.ball(H, (.092, .082, .115), SKIN, 40, 28, only('head'), face)
for y in (1, -1):
    body.ball(H + [.0775, .031 * y, .013], (.011, .015, .0085), lin('f0e6d8'), 12, 8, only('head'))
    body.ball(H + [.0855, .030 * y, .013], (.005, .0072, .0075), lin('1c0f08'), 10, 6, only('head'))
    body.tube([H + [.082, .012 * y, .036], H + [.084, .032 * y, .041], H + [.071, .05 * y, .034]], [.0035, .005, .003], lin('1f130f'), 6, only('head'))
body.tube([H + [.083, -.02, -.055], H + [.0895, 0, -.0535], H + [.083, .02, -.055]], [.002, .0045, .002], lin('7a3d33'), 6, only('head'))
for k in range(9):   # fringe
    y = (k - 4) * .015; body.tube([H + [.045, y * 1.2, .108], H + [.09, y * 1.15, .082], H + [.098, y + .007 * math.sin(k * 2.3), .05 + .008 * math.sin(k * 1.7)]], [.016, .012, .002], lin('1b1212'), 6, only('head'))
def hood(d, p):
    x, y, z = d.T; p = p.copy(); back = np.clip(-x, 0, 1)
    p[:, 0] -= .12 * back ** 2 * np.clip(z + .35, 0, 1); p[:, 2] += .05 * np.clip(.35 - x, 0, 1) * np.clip(z, 0, 1) ** 2 - .035 * np.clip(-z, 0, 1)
    p *= (1 + .025 * np.sin(8 * np.arctan2(y, x) + 4 * z) * back)[:, None]
    return p
h = Mesh().ball((0, 0, 0), (.138, .128, .158), lin('77625f'), 48, 30, None, hood)
keep = [q for q in h.f if np.mean([h.v[i][0] for i in q]) < .062 - .35 * max(0, -np.mean([h.v[i][2] for i in q]) - .08)]
hv = np.array(h.v) + H + [-.004, 0, .004]
cl.add(hv, keep, lin('77625f'), only('head'))
cl.add(hv + (H - hv) * .07, [q[::-1] for q in keep], INNER, only('head'))
rim = []   # the hood's rolled edge
for t in np.linspace(0, 2 * math.pi, 41):
    rim.append(H + [.066 - .05 * max(0, -math.cos(t)) , .113 * math.sin(t) * (1 if math.cos(t) > -.4 else .93), .139 * math.cos(t) + .012])
cl.tube(rim, .0125, lin('94796c'), 8, only('head'))
# scarf round the neck; its tail flies in the engine
sc = Mesh()
for k, (z, r) in enumerate(((1.352, .104), (1.378, .097), (1.40, .088))):
    t = np.linspace(0, 2 * math.pi, 40); sc.tube(np.stack([.018 + r * np.cos(t) * 1.05, r * np.sin(t) * 1.08, z - .012 * np.cos(t) + .006 * np.sin(t * 3 + k)], 1), .024 + .003 * np.sin(t * 5 + k * 2), TEAL, 10, lambda p: {'chest': .6, 'head': .4})
arm = bpy.data.armatures.new('Rig'); rig = bpy.data.objects.new('Rig', arm); bpy.context.scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig; bpy.ops.object.mode_set(mode='EDIT')
for n, (a, b, p) in BONES.items():
    e = arm.edit_bones.new(n); e.head, e.tail = a, b; e.parent = arm.edit_bones[p] if p else None
bpy.ops.object.mode_set(mode='OBJECT')
body.tinted(.18, 14); cl.tinted(.22, 9, 3); sc.tinted(.2, 20)
parts = [body.object('Body'), cl.object('Cloth'), sc.object('Scarf')]
occlude(parts, parts, 36, .22, .75)
for o in parts: o.parent = rig; m = o.modifiers.new('Rig', 'ARMATURE'); m.object = rig
# staff: the hand holds it at the origin
st = Mesh(); a = np.linspace(-.72, .80, 30); path = [(.006 * math.sin(z * 9), .004 * math.sin(z * 13), z) for z in a]
path += [(.075 - .075 * math.cos(t), 0, .80 + .085 * math.sin(t)) for t in np.linspace(.15, 4.1, 18)]
st.tube(path, np.interp(np.arange(len(path)), [0, 30, 48], [.014, .017, .012]), lin('6e4a2a'), 10)
st.tube([(.0, 0, z) for z in np.linspace(-.07, .07, 14)], [.0215 if i % 2 else .0185 for i in range(14)], LEATHER, 10); st.tinted(.4, 16)
save(sys.argv[1], [rig] + parts + [st.object('Staff')]); print('hero', sum(len(o.data.polygons) for o in parts))
