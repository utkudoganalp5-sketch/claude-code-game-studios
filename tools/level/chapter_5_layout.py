"""Lays out chapter 5 and writes src/chapters/chapter_5.tscn. Edit the tables, then from the repo root:
python3 tools/level/chapter_5_layout.py
Once someone edits the scene in the Godot editor, the scene leads and this file retires."""
import sys; from pathlib import Path; sys.path.insert(0, str(Path(__file__).parent))
from scene_writer import *

t = T()
t.n('Chapter5', 'Node2D', script='res://src/chapters/chapter_5.gd', data_path='"res://assets/data/chapter_5.json"', bridge_trace='""', palace=1.0, storm_from=6200.0, storm_to=10800.0)
t.n('Scenery', 'Node2D', z_index=-2)
KINDS = 'TENT FIRE JAR POST PALM PILLAR BROKEN_PILLAR ARCH GRASS BONES WALL WELL CART ROCK BANNER RIBS STALL SHELF SCALES LANTERN HOUSE RUIN CITY PALACE SCREEN MIRROR COLUMN CHAIR WINDOW'.split()
FAR = ('ARCH', 'PILLAR', 'BROKEN_PILLAR', 'COLUMN', 'WINDOW')
WALL = 'Color(0.2, 0.15, 0.2, 1)'
MIRRORS = [(1120,460,2),(1420,460,0),(1850,392,1),(2190,460,1),(4060,460,0),(5250,460,1),(6480,460,1),(8560,460,2),(9480,460,0),(11740,460,0),(12480,460,2)] # x, y, who looks out
PROPS = [
 # 1 the hall behind the door
 ('WINDOW',560,460),('COLUMN',180,460),('COLUMN',780,460),('WINDOW',1270,460),('COLUMN',1560,460),('BANNER',1720,392),('COLUMN',2020,392),
 # 2 two mirrors and a seal
 ('WINDOW',2640,460),('COLUMN',2820,460),('COLUMN',3240,460),('WINDOW',3820,460),
 # 3 two sets of tracks, and the plates
 ('COLUMN',4180,460),('WINDOW',4560,460),('COLUMN',4980,460),('BANNER',5160,460),('COLUMN',5380,460),('WINDOW',5760,460),('JAR',6120,460),('COLUMN',6240,460),
 # 4 the hunt
 ('BROKEN_PILLAR',6720,460),('WINDOW',6960,384),('COLUMN',7300,384),('BROKEN_PILLAR',7480,310),
 # 5 the lamps
 ('LANTERN',8190,460),('LANTERN',8480,460),('WINDOW',8420,460),('LANTERN',8800,460),('COLUMN',8950,460),('WINDOW',9150,460),('LANTERN',9250,460),('COLUMN',9380,460),
 # 6 the empty chair
 ('CHAIR',9840,460),('BANNER',9620,460),('BANNER',9960,460),('WINDOW',10240,460),('COLUMN',10060,460),('LANTERN',10560,460),
 # 7 the duel
 ('COLUMN',10700,460),('WINDOW',10960,460),('COLUMN',11160,460),('WINDOW',11360,460),('COLUMN',11560,460),
 # 8 Eli's own rooms
 ('LANTERN',11860,460),('WINDOW',12330,460),('COLUMN',12620,460),('LANTERN',12760,460),('WINDOW',13040,460),('LANTERN',13430,460),('COLUMN',13620,460),('WINDOW',13850,460),('LANTERN',14080,460),
]
for i, (k, x, y) in enumerate(PROPS + [('MIRROR', x, y) for x, y, _ in MIRRORS]):
    t.n(f'{k.title().replace("_", "")}{i}', 'Node2D', 'Scenery', script=C+'prop.gd', position=v(x, y), kind=KINDS.index(k), **({'ink': WALL, 'z_index': -1} if k in FAR else {}))
t.n('Glass', 'Node2D')
for i, (x, y, who) in enumerate(MIRRORS):
    t.n(f'Glass{i}', 'Node2D', 'Glass', script=G+'fx/mirror_glass.gd', position=v(x, y), shows=who)
t.n('Shafts', 'Node2D')
COLD = 'Color(0.66, 0.82, 1, 0.34)'
for n, x, y, w, sweep, period in [('Door',330,460,280.,0.,9.),('Glass',900,460,240.,0.,9.),('Double',4300,460,240.,0.,9.),('Refuge',8110,460,230.,0.,9.),('Round',8330,460,170.,0.,9.),
  ('Between',9700,460,240.,0.,9.),('Hall',10120,460,230.,0.,9.),('Extra',10420,460,260.,0.,9.),('DuelA',10930,460,200.,0.,9.),('DuelB',11350,460,200.,0.,9.),('Swept',12300,460,250.,0.,9.),('Last',13280,460,420.,0.,9.)]:
    t.n(n, 'Node2D', 'Shafts', script=G+'light/light_shaft.gd', position=v(x, y), width=w, sweep=sweep, sweep_period=period, **({} if n in ('Round', 'Extra', 'Last', 'Hall', 'DuelA', 'DuelB') else {'color': COLD}))
t.n('Ramp', 'StaticBody2D', script=C+'ground.gd', position=v(0, 0), surface=pts((-2000,3000),(-1900,3000)))
t.n('Ground', 'Node2D')
GROUND = [
 [(-900,460),(1640,460),(1642,392),(2060,392),(2062,460),(5900,460)],
 [(6050,460),(6860,460),(6862,384),(7060,384)],
 [(7210,384),(7400,384),(7402,310),(7560,310)],
 [(7848,310),(8000,310),(8002,460),(11900,460),(11902,392),(12020,392)],
 [(12170,392),(12230,392),(12232,460),(14700,460)],
]
for i, p in enumerate(GROUND):
    t.n(f'Ground{i+1}', 'StaticBody2D', 'Ground', script=C+'ground.gd', surface=pts(*p))
t.n('Edge', 'StaticBody2D', position=v(-300, 200))
t.n('Shape', 'CollisionShape2D', 'Edge', shape=t.r('RectangleShape2D', size=v(40, 900)))
t.n('Slabs', 'Node2D')
for i, (x, y) in enumerate(((7650,310),(7775,310))):
    t.n(f'Slab{i+1}', 'StaticBody2D', 'Slabs', script=G+'world/crumble_slab.gd', position=v(x, y))
t.n('Gates', 'Node2D')
for i, (x, y) in enumerate(((6700,460),(10590,460))):
    t.n(f'Gate{i+1}', 'StaticBody2D', 'Gates', script=G+'world/low_gate.gd', position=v(x, y))
t.n('Bridge', 'Node2D', script=G+'shadows/sand_bridge.gd', position=v(-2000, 3000), length=100.0, sag=4.0)
t.n('Mirrors', 'Node2D')
for n, x, aims, pools, fed in (('First',2450,((230,0),(500,0)),(200.,150.),False),('Second',2950,((180,0),(470,0)),(170.,130.),True)):
    t.n(n, 'Node2D', 'Mirrors', script=G+'light/light_mirror.gd', position=v(x, 460), color='Color(0.7, 0.86, 1, 0.42)', aims=pts(*aims), pools=f'PackedFloat32Array({pools[0]}, {pools[1]})', needs_light='true' if fed else 'false')
t.n('Lock', 'Node2D', script=G+'world/light_lock.gd', position=v(3420, 460), gate_offset=150.0)
t.n('Way', 'Node2D', script=G+'world/light_lock.gd', position=v(11600, 460), gate_offset=80.0)
t.n('Plates', 'Node2D')
for n, x, off in (('One',4800,720.),('Two',5700,640.)):
    t.n(n, 'Node2D', 'Plates', script=G+'world/shade_plate.gd', position=v(x, 460), gate_offset=off, close_rate=1.1)
t.n('Traces', 'Node2D')
for i, x, y in (('glass',900,460),('double',4300,460),('round',8330,460),('between',9700,460),('swept',12300,460)):
    t.n(i.title(), None, 'Traces', inst=G+'traces/trace_spot.tscn', position=v(x, y), trace_id=f'"{i}"')
def marks(group, spots):
    t.n(group, 'Node2D')
    for n, x, y in spots: t.n(n, 'Marker2D', group, position=v(x, y))
marks('Spawns', [('SleepA',8920,456),('SleepB',9190,456),('HallA',10180,456),('HallB',10480,456)])
# Moving, adding or removing one of these needs a new SaveStore.VERSION.
marks('Checkpoints', [('Start',330,458),('Mirrors',2380,456),('Double',4180,456),('Second',5570,456),('Chase',6590,456),('Lamps',8250,456),('Hall',9560,456),('Duel',10660,456),('Rooms',11780,456)])
marks('Hints', [('Lamps',8620,460)])
for n, x, y in (('Exit',13040,460),('ArenaLine',10780,460),('LooseLine',4310,460),('ChaseLine',6620,460),('Refuge',7980,460)):
    t.n(n, 'Marker2D', position=v(x, y))
t.n('Caravan', 'Node2D', script=C+'caravan.gd', position=v(-3000, 3000), visible='false')
t.n('Kerem', 'Node2D', 'Caravan', script=RIG, position=v(215, 2), kind=1)
t.n('Foes', 'Node2D')
t.n('Waves', 'Node2D')
t.n('Eli', 'Node2D', script=RIG, position=v(13330, 460), kind=1, has_lamp='true')
t.n('Ghost', 'Node2D', script=RIG, kind=3, visible='false')
t.n('Other', 'Node2D', script=RIG, kind=4, visible='false')
t.n('Shade', 'Node2D', script=G+'shadows/shadow_self.gd')
t.n('Rig', 'Node2D', 'Shade', script=RIG, kind=10)
t.n('Player', None, inst=G+'player/player.tscn', position=v(330, 458))
t.n('Camera', 'Camera2D', script='res://src/core/follow_camera.gd', process_callback=0)
t.n('Cutscenes', 'Node', script=G+'story/cutscene_player.gd')
t.w('src/chapters/chapter_5.tscn')
