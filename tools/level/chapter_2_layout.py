"""Lays out chapter 2 and writes src/chapters/chapter_2.tscn. Edit the tables, then from the repo root:
python3 tools/level/chapter_2_layout.py
Once someone edits the scene in the Godot editor, the scene leads and this file retires."""
import sys; from pathlib import Path; sys.path.insert(0, str(Path(__file__).parent))
from scene_writer import *

t = T()
t.n('Chapter2', 'Node2D', script='res://src/chapters/chapter_2.gd', data_path='"res://assets/data/chapter_2.json"', bridge_trace='"ledge"', night=1.0,
    boss_tuning=t.e('res://assets/data/weigher_tuning.tres', 'Resource'), boss_name='"weigher"', storm_from=9000.0, storm_to=13400.0)
t.n('Scenery', 'Node2D', z_index=-2)
WALL = 'Color(0.13, 0.15, 0.29, 1)'
MOON = 'Color(0.55, 0.74, 1, 0.42)'
KINDS = 'TENT FIRE JAR POST PALM PILLAR BROKEN_PILLAR ARCH GRASS BONES WALL WELL CART ROCK BANNER RIBS STALL SHELF SCALES LANTERN'.split()
FAR = ('ARCH', 'PILLAR', 'BROKEN_PILLAR', 'RIBS')
PROPS = [
 # 1 the road by night
 ('ROCK',-160,460),('GRASS',120,460),('CART',560,460),('JAR',690,460),('GRASS',1120,460),('PALM',1290,462),('BONES',1560,460),('ROCK',1840,460),('GRASS',2060,460),
 # 2 the first mirror
 ('PILLAR',2200,460),('POST',2585,462),('POST',3135,462),('GRASS',3280,460),('BROKEN_PILLAR',3420,460),
 # 3 the first Collector
 ('RIBS',3950,470),('PILLAR',4080,460),('BANNER',4470,460),('ARCH',4880,460),('GRASS',3560,460),('BONES',5030,460),
 # 4 the market
 ('LANTERN',5360,460),('STALL',5600,460),('SHELF',5880,460),('LANTERN',6060,460),('SCALES',6470,460),('SHELF',6720,460),('STALL',6990,460),('LANTERN',7160,460),('BANNER',5250,460),('JAR',5735,460),('JAR',7090,460),('TENT',5480,460),
 # 5 light from mirror to mirror
 ('ARCH',7300,460),('BROKEN_PILLAR',7620,460),('PILLAR',8080,460),('GRASS',8390,460),('ROCK',8900,460),
 # 6 the one who waits
 ('BANNER',9040,460),('PILLAR',9450,460),('RIBS',9860,470),('ARCH',10330,460),('GRASS',10560,460),
 # 7 the crust and the two
 ('BONES',10780,460),('BROKEN_PILLAR',11480,460),('RIBS',12080,470),('GRASS',11760,460),('GRASS',12480,460),
 # 8 the weighing court
 ('BANNER',12700,370),('SHELF',12870,370),('PILLAR',13160,560),('ARCH',13500,560),('PILLAR',13860,560),('ARCH',14130,560),
 # 9 the well
 ('GRASS',14500,370),('BONES',14700,370),('WELL',15210,370),('JAR',15300,370),
]
for i, (k, x, y) in enumerate(PROPS):
    t.n(f'{k.title().replace("_", "")}{i}', 'Node2D', 'Scenery', script=C+'prop.gd', position=v(x, y), kind=KINDS.index(k), **({'ink': WALL, 'z_index': -1} if k in FAR else {}))

t.n('Shafts', 'Node2D')
for n, x, y, w, sweep, period in [('Road',960,460,280.,0.,9.),('Ledge',2300,460,170.,0.,9.),('CollectA',3830,460,190.,0.,9.),('CollectB',4260,460,190.,0.,9.),('CollectC',4680,460,190.,0.,9.),
  ('Scales',6320,460,260.,0.,9.),('Decoy',9450,460,200.,0.,9.),('Guard',9790,460,330.,0.,9.),('Well',15050,370,320.,0.,9.)]:
    t.n(n, 'Node2D', 'Shafts', script=G+'light/light_shaft.gd', position=v(x, y), width=w, sweep=sweep, sweep_period=period, color=MOON)
# name, x, y, aims, pools, needs light. Aims are relative; the first is where it rests.
t.n('Mirrors', 'Node2D')
for n, x, y, aims, pools, needs in [
  ('Bridge',2430,460,[(-230,0),(430,0)],[180,640],False),
  ('ChainA',7350,460,[(-170,0),(500,-100)],[180,170],False),
  ('ChainB',7850,360,[(360,100),(710,100)],[270,190],True),
  ('Pair',11640,460,[(230,0),(610,0)],[260,260],False),
  ('ArenaA',13270,560,[(-90,0),(230,0),(460,0)],[110,300,300],False),
  ('ArenaB',14010,560,[(90,0),(-230,0),(-460,0)],[110,300,300],False)]:
    t.n(n, 'Node2D', 'Mirrors', script=G+'light/light_mirror.gd', position=v(x, y), aims=pts(*aims), pools='PackedFloat32Array('+', '.join(map(str, pools))+')', needs_light=str(needs).lower(), color=MOON)
t.n('Ramp', 'StaticBody2D', script=C+'ground.gd', position=v(0, 0), surface=pts((13900,560),(14280,372),(14320,370)))
t.n('Ground', 'Node2D')
GROUND = [
 [(-900,460),(-420,452),(-300,460),(400,460),(700,456),(1000,460),(2600,460)],
 [(3120,460),(7760,460),(7762,360),(7960,360),(7962,460),(10900,460)],
 [(11330,460),(12600,460),(12602,370),(13000,370),(13002,560),(14300,560),(14302,370),(15320,370),(15440,350),(15700,336),(17400,336)],
]
for i, p in enumerate(GROUND):
    t.n(f'Ground{i+1}', 'StaticBody2D', 'Ground', script=C+'ground.gd', surface=pts(*p))
t.n('Edge', 'StaticBody2D', position=v(-420, 200))
t.n('Shape', 'CollisionShape2D', 'Edge', shape=t.r('RectangleShape2D', size=v(40, 900)))
t.n('Slabs', 'Node2D')
for i, x in enumerate((10975, 11120, 11265)):
    t.n(f'Slab{i+1}', 'StaticBody2D', 'Slabs', script=G+'world/crumble_slab.gd', position=v(x, 460))
t.n('Gates', 'Node2D')
for i, (x, y) in enumerate(((12440,460),)):
    t.n(f'Gate{i+1}', 'StaticBody2D', 'Gates', script=G+'world/low_gate.gd', position=v(x, y))
t.n('Bridge', 'Node2D', script=G+'shadows/sand_bridge.gd', position=v(2600, 460), length=520.0, sag=12.0)
t.n('Locks', 'Node2D')
t.n('Seal', 'Node2D', 'Locks', script=G+'world/light_lock.gd', position=v(8560, 460), gate_offset=150.0)
t.n('Collectors', 'Node2D')
t.n('Walker', 'Node2D', 'Collectors', script=G+'enemies/collector.gd', position=v(3720, 460), patrol=1080.0, facing=1.0)
t.n('Guard', 'Node2D', 'Collectors', script=G+'enemies/collector.gd', position=v(10020, 460), sight=640.0)
t.n('Traces', 'Node2D')
for i, x, y in (('trail',960,460),('ledge',2300,460),('scales',6320,460),('decoy',9180,460),('mouth',15000,370)):
    t.n(i.title(), None, 'Traces', inst=G+'traces/trace_spot.tscn', position=v(x, y), trace_id=f'"{i}"')
def marks(group, spots):
    t.n(group, 'Node2D')
    for n, x, y in spots: t.n(n, 'Marker2D', group, position=v(x, y))
marks('Spawns', [('Seal',8210,456),('Digger',12080,456),('Boss',13700,552)])
# Moving, adding or removing one of these needs a new SaveStore.VERSION.
marks('Checkpoints', [('Start',300,458),('Ledge',2080,456),('Across',3220,456),('Market',5230,456),('Mirrors',7220,456),('Gate',8800,456),('Crust',10560,456),('Shore',11400,456),('Brink',12660,366),('Ridge',14420,366)])
marks('Hints', [('Trail',760,460),('Mirror',2370,460),('Chain',7260,460),('Lock',8440,460),('Slab',10760,460),('Digger',11480,460)])
for n, x, y in (('Exit',15130,370),('ArenaLine',13150,560),('CollectorLine',3420,460),('MarketLine',5420,460),('DecoyGoal',9450,460),('DecoyDark',9290,460)):
    t.n(n, 'Marker2D', position=v(x, y))
t.n('Caravan', 'Node2D', script=C+'caravan.gd', position=v(15500, 336), sand='Color(0.32, 0.4, 0.62, 1)')
t.n('Kerem', 'Node2D', 'Caravan', script=RIG, position=v(215, 2), kind=1)
t.n('Foes', 'Node2D')
t.n('Waves', 'Node2D')
t.n('Holder', 'Node2D', script=G+'shadows/sand_holder.gd')
t.n('Rig', 'Node2D', 'Holder', script=RIG, kind=3)
t.n('Ghost', 'Node2D', script=RIG, kind=3, visible='false')
t.n('Other', 'Node2D', script=RIG, kind=4, visible='false')
t.n('Player', None, inst=G+'player/player.tscn', position=v(300, 458))
t.n('Camera', 'Camera2D', script='res://src/core/follow_camera.gd', process_callback=0)
t.n('Cutscenes', 'Node', script=G+'story/cutscene_player.gd')
t.w('src/chapters/chapter_2.tscn')
