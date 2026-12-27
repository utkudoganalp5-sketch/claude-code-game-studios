"""Lays out chapter 1 and writes src/chapters/chapter_1.tscn. Edit the tables, then from the repo root:
python3 -I tools/level/chapter_1_layout.py
Once someone edits the scene in the Godot editor, the scene leads and this file retires."""
import re
class T:
    def __init__(s): s.ext={}; s.sub=[]; s.nodes=[]
    def e(s,path,kind="Script"):
        if path not in s.ext: s.ext[path]=(f"e{len(s.ext)+1}",kind)
        return f'ExtResource("{s.ext[path][0]}")'
    def r(s,kind,**p):
        i=f"s{len(s.sub)+1}"; s.sub.append((i,kind,p)); return f'SubResource("{i}")'
    def n(s,name,typ=None,parent=".",script=None,inst=None,unique=False,**p):
        if script: p={'script':s.e(script),**p}
        h=f'[node name="{name}"'+(f' type="{typ}"' if typ else '')
        if s.nodes: h+=f' parent="{parent}"'
        if inst: h+=f' instance={s.e(inst,"PackedScene")}'
        s.nodes.append((h+']',unique,p))
    def w(s,f):
        o=['[gd_scene format=3]\n']
        for p,(i,k) in s.ext.items(): o.append(f'[ext_resource type="{k}" path="{p}" id="{i}"]')
        o.append('')
        for i,k,p in s.sub: o.append(f'[sub_resource type="{k}" id="{i}"]\n'+''.join(f'{a} = {b}\n' for a,b in p.items()))
        for h,u,p in s.nodes: o.append(h+'\n'+('unique_name_in_owner = true\n' if u else '')+''.join(f'{a} = {b}\n' for a,b in p.items()))
        open(f,'w').write('\n'.join(o))
G = 'res://src/gameplay/'
C = 'res://src/world/'
RIG = G + 'rig/silhouette_rig.gd'
def v(x, y): return f'Vector2({x}, {y})'
def pts(*a): return 'PackedVector2Array(' + ', '.join(str(x) for p in a for x in p) + ')'

t = T()
t.n('Chapter1', 'Node2D', script='res://src/chapters/chapter.gd')
t.n('Scenery', 'Node2D', z_index=-2)
WALL = 'Color(0.27, 0.16, 0.29, 1)'
KINDS = 'TENT FIRE JAR POST PALM PILLAR BROKEN_PILLAR ARCH GRASS BONES WALL WELL CART ROCK BANNER RIBS'.split()
FAR = ('ARCH', 'PILLAR', 'BROKEN_PILLAR', 'RIBS')
PROPS = [
 # 1 camp
 ('TENT',120,460),('FIRE',560,460),('JAR',-75,460),('JAR',-108,462),('PALM',-240,460),('PALM',760,462),('GRASS',650,460),('GRASS',900,460),('BONES',1430,400),('GRASS',1330,400),
 # 2 dry riverbed and well
 ('PALM',1660,460),('ROCK',1880,462),('GRASS',2330,430),('ROCK',2650,462),('GRASS',2760,460),('WELL',2930,460),('JAR',3020,460),('GRASS',3200,460),('BROKEN_PILLAR',3480,460),
 ('GRASS',3820,262),('BANNER',4010,262),('BONES',4180,262),('ROCK',4400,364),('GRASS',4590,460),('PALM',5210,460),
 # 3 bridge
 ('POST',5485,462),('POST',6035,462),('GRASS',6220,460),('BROKEN_PILLAR',6440,460),('BONES',6660,460),
 # 4 the first Susuz
 ('ARCH',6860,460),('PILLAR',7200,460),('BROKEN_PILLAR',7560,460),('GRASS',7700,460),('GRASS',7900,390),
 # 5 where the caravan rested
 ('BANNER',8130,460),('TENT',8330,460),('CART',8820,460),('JAR',8700,460),('JAR',8655,462),('FIRE',9010,460),('BANNER',9180,460),('BONES',9290,460),
 # 6 the gate
 ('PILLAR',9420,460),('ARCH',9760,460),('ROCK',10300,460),('GRASS',10410,460),
 # 7 the sleepers
 ('BANNER',10550,380),('RIBS',11150,470),('GRASS',10830,460),('ROCK',11450,460),('GRASS',11600,460),('RIBS',11950,470),('BONES',11830,460),('BROKEN_PILLAR',12330,460),('GRASS',12600,385),
 # 8 hall
 ('BROKEN_PILLAR',12960,460),('GRASS',13150,460),('PILLAR',13420,460),('ARCH',13700,460),('PILLAR',14010,460),('ARCH',14290,460),('BROKEN_PILLAR',14520,460),
 # 9 sunken court, 10 ridge
 ('BANNER',14860,370),('BONES',14990,370),('PILLAR',15230,560),('ARCH',15560,560),('RIBS',15900,570),('PILLAR',16100,560),('ARCH',16340,560),('GRASS',16700,370),('BONES',16860,370),
]
for i, (k, x, y) in enumerate(PROPS):
    t.n(f'{k.title().replace("_", "")}{i}', 'Node2D', 'Scenery', script=C+'prop.gd', position=v(x, y), kind=KINDS.index(k), **({'ink': WALL, 'z_index': -1} if k in FAR else {}))
t.n('Shafts', 'Node2D')
for n, x, y, w, sweep, period in [('Camp',430,460,260.,0.,9.),('Well',2990,460,300.,0.,9.),('Ledge',4090,262,240.,0.,9.),('Bridge',5550,460,210.,430.,15.),('First',7400,460,300.,0.,9.),
  ('Rest',8600,460,280.,0.,9.),('Plate',9560,460,230.,420.,12.),('Refuge',11530,460,260.,0.,9.),('Hall',13860,460,340.,0.,9.),('Last',14330,460,220.,0.,9.),
  ('CourtA',15420,560,250.,260.,11.),('CourtB',16180,560,250.,-260.,13.)]:
    t.n(n, 'Node2D', 'Shafts', script=G+'light/light_shaft.gd', position=v(x, y), width=w, sweep=sweep, sweep_period=period)
t.n('Ramp', 'StaticBody2D', script=C+'ground.gd', position=v(0, 0), surface=pts((16100,560),(16480,372),(16520,370)))
t.n('Ground', 'Node2D')
GROUND = [
 [(-900,460),(-420,452),(-300,460),(1020,460),(1060,462),(1062,400),(1500,400),(1502,462),(2100,460)],
 [(2230,430),(2420,430)],
 [(2550,460),(3698,462),(3700,262),(4300,262),(4302,362),(4480,362),(4482,460),(4700,460)],
 [(5130,460),(5500,460)],
 [(6020,460),(6600,460),(6800,464),(7800,460),(7802,390),(8000,390),(8002,460),(10480,460),(10482,380),(10620,380),(10622,460),(12500,460),(12502,385),(12700,385),(12702,460),
  (14590,460),(14592,370),(15100,370),(15102,560),(16500,560),(16502,370),(17150,372),(17300,350),(17600,336),(19100,336)],
]
for i, p in enumerate(GROUND):
    t.n(f'Ground{i+1}', 'StaticBody2D', 'Ground', script=C+'ground.gd', surface=pts(*p))
t.n('Edge', 'StaticBody2D', position=v(-420, 200))
t.n('Shape', 'CollisionShape2D', 'Edge', shape=t.r('RectangleShape2D', size=v(40, 900)))
t.n('Slabs', 'Node2D')
for i, x in enumerate((4775, 4920, 5065)):
    t.n(f'Slab{i+1}', 'StaticBody2D', 'Slabs', script=G+'world/crumble_slab.gd', position=v(x, 460))
t.n('Stones', 'Node2D')
t.n('Stone1', 'CharacterBody2D', 'Stones', script=G+'world/push_stone.gd', position=v(3330, 459), reach=v(240, 321))
t.n('Shape', 'CollisionShape2D', 'Stones/Stone1', position=v(0, -46), shape=t.r('RectangleShape2D', size=v(92, 92)))
t.n('Bridge', 'Node2D', script=G+'shadows/sand_bridge.gd', position=v(5500, 460), length=520.0, sag=12.0)
t.n('Gate', 'Node2D', script=G+'world/weight_gate.gd', position=v(9700, 460))
t.n('Traces', 'Node2D')
for i, x in (('bedside',400),('well',3040),('bridge',5390),('caravan',8560),('plate',9480),('lure',13330)):
    t.n(i.title(), None, 'Traces', inst=G+'traces/trace_spot.tscn', position=v(x, 460), trace_id=f'"{i}"')
def marks(group, spots):
    t.n(group, 'Node2D')
    for n, x, y in spots: t.n(n, 'Marker2D', group, position=v(x, y))
marks('Spawns', [('First',7040,458),('SleepA',10950,456),('SleepB',11350,456),('SleepC',11740,456),('SleepD',12100,456),('HallA',13640,456),('HallB',14080,456),('Giant',15950,552)])
# Moving, adding or removing one of these needs a new SaveStore.VERSION.
marks('Checkpoints', [('Start',330,458),('Road',720,458),('Gap',1960,458),('Well',2750,456),('Plateau',3770,258),('Crust',4540,456),('Shore',5230,456),('Across',6160,456),('Rest',8060,456),
  ('Gate',9350,456),('Sleepers',10510,376),('Hall',13140,456),('Brink',14700,366),('Ridge',16600,366)])
marks('Hints', [('Jump',880,460),('Stone',3180,460),('Slab',4580,460),('Plate',9400,460),('Gust',10500,380)])
for n, x, y in (('LureGoal',13860,460),('Exit',16920,370),('WatchPoint',6640,460),('ArenaLine',15240,560)):
    t.n(n, 'Marker2D', position=v(x, y))
t.n('Caravan', 'Node2D', script=C+'caravan.gd', position=v(17520, 336))
t.n('Kerem', 'Node2D', 'Caravan', script=RIG, position=v(215, 2), kind=1)
t.n('Foes', 'Node2D')
t.n('Waves', 'Node2D')
t.n('Lure', None, inst=G+'shadows/sand_lure.tscn')
t.n('Holder', 'Node2D', script=G+'shadows/sand_holder.gd')
t.n('Rig', 'Node2D', 'Holder', script=RIG, kind=3)
t.n('Ghost', 'Node2D', script=RIG, kind=3, visible='false')
t.n('Player', None, inst=G+'player/player.tscn', position=v(330, 458))
t.n('Gusts', 'Node2D', script=G+'world/gust_zone.gd', position=v(10640, 460), length=1860.0)
t.n('Camera', 'Camera2D', script='res://src/core/follow_camera.gd', process_callback=0)
t.n('Cutscenes', 'Node', script=G+'story/cutscene_player.gd')
t.w('src/chapters/chapter_1.tscn')
