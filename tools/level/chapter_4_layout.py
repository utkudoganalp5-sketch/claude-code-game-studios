"""Lays out chapter 4 and writes src/chapters/chapter_4.tscn. Edit the tables, then from the repo root:
python3 tools/level/chapter_4_layout.py
Once someone edits the scene in the Godot editor, the scene leads and this file retires."""
import sys; from pathlib import Path; sys.path.insert(0, str(Path(__file__).parent))
from scene_writer import *

t = T()
t.n('Chapter4', 'Node2D', script='res://src/chapters/chapter_4.gd', data_path='"res://assets/data/chapter_4.json"', bridge_trace='""', buried=1.0, storm_from=9600.0, storm_to=13800.0)
t.n('Scenery', 'Node2D', z_index=-2)
KINDS = 'TENT FIRE JAR POST PALM PILLAR BROKEN_PILLAR ARCH GRASS BONES WALL WELL CART ROCK BANNER RIBS STALL SHELF SCALES LANTERN HOUSE RUIN CITY PALACE SCREEN'.split()
FAR = ('ARCH', 'PILLAR', 'BROKEN_PILLAR', 'RIBS', 'HOUSE', 'RUIN', 'CITY', 'PALACE')
WALL = 'Color(0.2, 0.15, 0.2, 1)'
PROPS = [
 # 1 behind the door
 ('ARCH',60,460),('JAR',240,460),('LANTERN',520,460),('HOUSE',900,460),('JAR',1080,460),('RUIN',1330,460),('BANNER',1560,460),('HOUSE',1800,460),
 # 2 the street of the wind
 ('SCREEN',2460,460),('SCREEN',2860,460),('SCREEN',3260,460),('RUIN',2660,460),('RUIN',3060,460),('BONES',2980,460),('BANNER',3560,460),
 # 3 the longest line
 ('STALL',4100,460),('SCALES',4010,460),('LANTERN',3840,460),('RUIN',4360,460),
 # 4 sleepers
 ('HOUSE',4760,460),('PILLAR',5080,460),('HOUSE',5400,460),('BROKEN_PILLAR',5700,460),
 # 5 roofs
 ('LANTERN',6180,160),('BANNER',6480,160),('JAR',6560,160),('POST',7040,160),('BANNER',7930,160),
 # 6 the held shutter
 ('RUIN',8700,460),('HOUSE',9000,460),('LANTERN',9060,460),('BANNER',9760,160),('PILLAR',10010,160),
 # 7 the square before the run
 ('ARCH',10620,460),('STALL',10820,460),
 # 8 the run
 ('HOUSE',11350,460),('RUIN',11900,460),('PILLAR',12350,380),('HOUSE',12900,460),('ARCH',13350,460),('RUIN',14150,300),('BROKEN_PILLAR',14500,460),('HOUSE',15050,460),('PILLAR',15500,460),('RUIN',15800,460),
 # 9 beyond the gate
 ('GRASS',16480,370),('BONES',16800,370),('PALACE',17700,350),
]
for i, (k, x, y) in enumerate(PROPS):
    t.n(f'{k.title().replace("_", "")}{i}', 'Node2D', 'Scenery', script=C+'prop.gd', position=v(x, y), kind=KINDS.index(k), **({'ink': WALL, 'z_index': -1} if k in FAR else {}))
t.n('Shafts', 'Node2D')
for n, x, y, w, sweep, period in [('Door',330,460,300.,0.,9.),('Doors',900,460,240.,0.,9.),('Queue',3960,460,300.,0.,9.),('SleepA',4920,460,180.,0.,9.),('Fight',5590,460,300.,0.,9.),
  ('Name',6260,160,260.,0.,9.),('Hold',9150,460,220.,0.,9.),('Roof',10060,160,260.,0.,9.),('Gate',10760,460,260.,0.,9.),('Last',16060,460,230.,0.,9.),('Out',16600,370,360.,0.,9.)]:
    t.n(n, 'Node2D', 'Shafts', script=G+'light/light_shaft.gd', position=v(x, y), width=w, sweep=sweep, sweep_period=period)
t.n('Ramp', 'StaticBody2D', script=C+'ground.gd', position=v(0, 0), surface=pts((-2000,3000),(-1900,3000)))
t.n('Ground', 'Node2D')
GROUND = [
 [(-900,460),(-300,452),(-100,460),(1640,460),(1642,400),(1900,400),(1902,460),(6050,460),(6052,160),(6700,160)],
 [(6860,160),(7130,160)],
 [(7270,160),(7430,160)],
 [(7760,160),(8180,160),(8182,300),(8420,300),(8422,460),(9610,460),(9612,160),(10180,160),(10182,310),(10380,310),(10382,460),(11520,460)],
 [(11680,460),(12080,460),(12082,380),(12460,380),(12462,460),(12640,460)],
 [(13140,460),(13560,460),(13562,300),(14330,300),(14332,460),(14700,460)],
 [(15112,460),(16200,460),(16420,370),(17300,362),(17500,350),(19100,350)],
]
for i, p in enumerate(GROUND):
    t.n(f'Ground{i+1}', 'StaticBody2D', 'Ground', script=C+'ground.gd', surface=pts(*p))
t.n('Edge', 'StaticBody2D', position=v(-300, 200))
t.n('Shape', 'CollisionShape2D', 'Edge', shape=t.r('RectangleShape2D', size=v(40, 900)))
t.n('Slabs', 'Node2D')
for i, (x, y) in enumerate(((12805,460),(13010,460),(14790,460),(14920,460),(15050,460))):
    t.n(f'Slab{i+1}', 'StaticBody2D', 'Slabs', script=G+'world/crumble_slab.gd', position=v(x, y))
t.n('Gates', 'Node2D')
for i, (x, y) in enumerate(((11300,460),(15600,460))):
    t.n(f'Gate{i+1}', 'StaticBody2D', 'Gates', script=G+'world/low_gate.gd', position=v(x, y))
t.n('Bridge', 'Node2D', script=G+'shadows/sand_bridge.gd', position=v(-2000, 3000), length=100.0, sag=4.0)
t.n('Shutters', 'Node2D')
for n, x, y, dx, w, h, time, always in [('First',5830,460,150.,120.,370.,5.,False),('Gap',7330,160,235.,230.,190.,6.,False),('Held',9150,460,390.,120.,370.,.8,False),('Run',13440,460,60.,110.,260.,1.,True)]:
    t.n(n, 'Node2D', 'Shutters', script=G+'world/wind_shutter.gd', position=v(x, y), shaft_x=dx, shaft_width=w, lift_height=h, open_time=time, **({'always': 'true'} if always else {}))
t.n('Traces', 'Node2D')
for i, x, y in (('doors',900,460),('queue',3960,460),('name',6260,160),('roof',8000,160),('shutter',8900,460),('gate',10760,460)):
    t.n(i.title(), None, 'Traces', inst=G+'traces/trace_spot.tscn', position=v(x, y), trace_id=f'"{i}"')
def marks(group, spots):
    t.n(group, 'Node2D')
    for n, x, y in spots: t.n(n, 'Marker2D', group, position=v(x, y))
marks('Spawns', [('SleepA',4760,456),('SleepB',5080,456),('Digger',5400,456),('Roof',9900,156)])
# Moving, adding or removing one of these needs a new SaveStore.VERSION.
marks('Checkpoints', [('Start',330,458),('Street',1960,456),('Queue',3700,456),('Sleepers',4240,456),('Lift',5740,456),('Name',6120,156),('Ledge',7820,156),('Held',8560,456),('Square',10480,456),('Run',11040,456),('Middle',13200,456)])
marks('Hints', [('Doors',620,460),('Sleepers',4240,460),('Digger',5130,460),('Shutter',5700,460),('Timed',7270,160)])
for n, x, y in (('Exit',16440,370),('ArenaLine',30000,460),('ChaseLine',11000,460)):
    t.n(n, 'Marker2D', position=v(x, y))
t.n('StormGate', 'Node2D', script=G+'world/storm_gate.gd', position=v(16120, 460), z_index=-1)
t.n('Caravan', 'Node2D', script=C+'caravan.gd', position=v(-3000, 3000), visible='false')
t.n('Kerem', 'Node2D', 'Caravan', script=RIG, position=v(215, 2), kind=1)
t.n('Foes', 'Node2D')
t.n('Waves', 'Node2D')
for n in ('Holder', 'Keeper'):
    t.n(n, 'Node2D', script=G+'shadows/sand_holder.gd')
    t.n('Rig', 'Node2D', n, script=RIG, kind=3)
t.n('Ghost', 'Node2D', script=RIG, kind=3, visible='false')
t.n('Other', 'Node2D', script=RIG, kind=4, visible='false')
t.n('Player', None, inst=G+'player/player.tscn', position=v(330, 458))
t.n('Wind', 'Node2D', script=G+'world/great_wind.gd', position=v(2120, 460), length=1360.0, calm_time=3.4, blow_time=3.0, walls='PackedFloat32Array(340, 740, 1140)')
t.n('Front', 'Node2D', script=G+'world/storm_front.gd', visible='false', z_index=3)
t.n('Scarf', 'Node2D', script=G+'fx/scarf_scrap.gd', visible='false')
t.n('Camera', 'Camera2D', script='res://src/core/follow_camera.gd', process_callback=0)
t.n('Cutscenes', 'Node', script=G+'story/cutscene_player.gd')
t.w('src/chapters/chapter_4.tscn')
