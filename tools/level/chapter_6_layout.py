"""Lays out chapter 6 and writes src/chapters/chapter_6.tscn. Edit the tables, then from the repo root:
python3 tools/level/chapter_6_layout.py
Once someone edits the scene in the Godot editor, the scene leads and this file retires."""
import sys; from pathlib import Path; sys.path.insert(0, str(Path(__file__).parent))
from scene_writer import *

t = T()
t.n('Chapter6', 'Node2D', script='res://src/chapters/chapter_6.gd', data_path='"res://assets/data/chapter_6.json"', bridge_trace='""', boss_tuning=t.e('res://assets/data/master_tuning.tres', 'Resource'), storm_from=2600.0, storm_to=9400.0)
t.n('Scenery', 'Node2D', z_index=-2)
KINDS = 'TENT FIRE JAR POST PALM PILLAR BROKEN_PILLAR ARCH GRASS BONES WALL WELL CART ROCK BANNER RIBS STALL SHELF SCALES LANTERN HOUSE RUIN CITY PALACE SCREEN MIRROR COLUMN CHAIR WINDOW'.split()
FAR = ('ARCH', 'PILLAR', 'BROKEN_PILLAR', 'RIBS', 'RUIN', 'PALACE', 'COLUMN')
WALL = 'Color(0.2, 0.15, 0.2, 1)'
PROPS = [
 # 1 out of the palace
 ('COLUMN',60,460),('ARCH',240,460),('COLUMN',480,460),('BANNER',700,460),('GRASS',820,460),('ROCK',1120,460),('PALM',1400,460),('GRASS',1560,460),('BONES',1820,460),('POST',2090,460),
 # 2 the gap the lamp bridges
 ('POST',2880,460),('GRASS',3020,460),('RIBS',3300,460),('PALM',3620,460),
 # 3 sleepers
 ('RUIN',4080,460),('CART',4330,460),('BROKEN_PILLAR',4560,460),('ROCK',4760,460),
 # 4 the wind
 ('BANNER',5080,460),('SCREEN',5480,460),('SCREEN',5880,460),('SCREEN',6280,460),('BONES',5700,460),('RUIN',6080,460),
 # 5 a cold fire
 ('ROCK',6700,460),('TENT',7010,460),('PALM',7220,460),('GRASS',7450,460),('JAR',7560,460),
 # 6 the merchant's court
 ('ARCH',8060,460),('PILLAR',8300,460),('STALL',8520,460),('BROKEN_PILLAR',8900,460),('ARCH',9240,460),
 # 7 the scales
 ('BANNER',9900,460),('PILLAR',10080,460),('SCALES',10520,460),('PILLAR',10700,460),('BANNER',10820,460),('CART',11050,460),
 # 8 home
 ('PALM',14760,460),('TENT',14990,460),('FIRE',15275,460),('GRASS',15420,460),('PALM',15620,460),('WELL',15860,460),('GRASS',16050,460),('ROCK',14620,460),
]
for i, (k, x, y) in enumerate(PROPS):
    t.n(f'{k.title().replace("_", "")}{i}', 'Node2D', 'Scenery', script=C+'prop.gd', position=v(x, y), kind=KINDS.index(k), **({'ink': WALL, 'z_index': -1} if k in FAR else {}))
t.n('Shafts', 'Node2D')
for n, x, w, sweep, period in [('Beside',900,260.,0.,9.),('Cloak',6880,260.,0.,9.),('DawnA',8380,190.,190.,11.),('DawnB',8960,190.,-190.,13.),('Home',15180,380.,0.,9.)]:
    t.n(n, 'Node2D', 'Shafts', script=G+'light/light_shaft.gd', position=v(x, 460), width=w, sweep=sweep, sweep_period=period, **({'color': 'Color(0.72, 0.84, 1, 0.3)'} if n == 'Beside' else {}))
t.n('Ramp', 'StaticBody2D', script=C+'ground.gd', position=v(0, 0), surface=pts((9380,540),(9400,460),(9700,460),(9720,540)))
t.n('Ground', 'Node2D')
GROUND = [
 [(-900,460),(-300,452),(-100,460),(1640,460),(1642,400),(1960,400),(1962,460),(2140,460)],
 [(2820,460),(3780,460),(4980,460),(4982,392),(5130,392),(5132,460),(6500,460),(6640,460),(7640,460),(7642,392),(7760,392)],
 [(7900,392),(8000,392),(8002,460),(9400,460)],
 [(9700,460),(11600,460)],
 [(13900,460),(17600,460)],
]
for i, p in enumerate(GROUND):
    t.n(f'Ground{i+1}', 'StaticBody2D', 'Ground', script=C+'ground.gd', surface=pts(*p))
t.n('Edge', 'StaticBody2D', position=v(-300, 200))
t.n('Shape', 'CollisionShape2D', 'Edge', shape=t.r('RectangleShape2D', size=v(40, 900)))
t.n('EdgeFar', 'StaticBody2D', position=v(10960, 200))
t.n('Shape', 'CollisionShape2D', 'EdgeFar', shape=t.r('RectangleShape2D', size=v(40, 900)))
t.n('Slabs', 'Node2D')
t.n('Bridge', 'Node2D', script=G+'shadows/sand_bridge.gd', position=v(2140, 460), length=680.0, sag=18.0, linger=.8)
t.n('Traces', 'Node2D')
for i, x in (('beside',900),('cloak',6880),('all',10410),('his',10790)):
    t.n(i.title(), None, 'Traces', inst=G+'traces/trace_spot.tscn', position=v(x, 460), trace_id=f'"{i}"')
def marks(group, spots):
    t.n(group, 'Node2D')
    for n, x, y in spots: t.n(n, 'Marker2D', group, position=v(x, y))
marks('Spawns', [('SleepA',4180,456),('Digger',4640,456),('Boss',8820,456)])
# Moving, adding or removing one of these needs a new SaveStore.VERSION.
marks('Checkpoints', [('Start',330,458),('Bridge',2020,456),('Sleepers',3800,456),('Wind',4860,456),('Cloak',6620,456),('Court',7980,388),('Scales',9900,456)])
marks('Hints', [('Lamp',640,460),('Sleepers',3800,460),('Digger',4300,460)])
for n, x in (('Exit',30000),('ArenaLine',8330),('BridgeLine',2080),('Plaza',10230)):
    t.n(n, 'Marker2D', position=v(x, 460))
for n, x in (('Give',10520),('Stay',10110)):
    t.n(n, 'Node2D', script=G+'story/choice_mark.gd', position=v(x, 460))
t.n('Caravan', 'Node2D', script=C+'caravan.gd', position=v(-3000, 3000), visible='false')
t.n('Kerem', 'Node2D', 'Caravan', script=RIG, position=v(215, 2), kind=1)
t.n('Foes', 'Node2D')
t.n('Waves', 'Node2D')
t.n('Ghost', 'Node2D', script=RIG, kind=3, visible='false')
t.n('Other', 'Node2D', script=RIG, kind=4, visible='false')
t.n('Eli', 'Node2D', script=G+'rig/companion.gd', kind=1, has_lamp='true', position=v(270, 460))
t.n('Lamp', 'Node2D', 'Eli', script=G+'light/lamp_light.gd', width=330.0, color='Color(1, 0.76, 0.44, 1)')
t.n('Player', None, inst=G+'player/player.tscn', position=v(330, 458))
t.n('Wind', 'Node2D', script=G+'world/great_wind.gd', position=v(5140, 460), length=1300.0, calm_time=3.6, blow_time=3.0, walls='PackedFloat32Array(340, 740, 1140)')
t.n('Camera', 'Camera2D', script='res://src/core/follow_camera.gd', process_callback=0)
t.n('Cutscenes', 'Node', script=G+'story/cutscene_player.gd')
t.w('src/chapters/chapter_6.tscn')
