"""Lays out chapter 3 and writes src/chapters/chapter_3.tscn. Edit the tables, then from the repo root:
python3 tools/level/chapter_3_layout.py
Once someone edits the scene in the Godot editor, the scene leads and this file retires."""
import sys; from pathlib import Path; sys.path.insert(0, str(Path(__file__).parent))
from scene_writer import *

t = T()
t.n('Chapter3', 'Node2D', script='res://src/chapters/chapter_3.gd', data_path='"res://assets/data/chapter_3.json"', bridge_trace='"fall"', night=1.0, deep=1.0,
    boss_tuning=t.e('res://assets/data/echo_tuning.tres', 'Resource'), boss_name='"echo"', storm_from=90000.0, storm_to=99000.0)
KINDS = 'TENT FIRE JAR POST PALM PILLAR BROKEN_PILLAR ARCH GRASS BONES WALL WELL CART ROCK BANNER RIBS STALL SHELF SCALES LANTERN HOUSE RUIN CITY'.split()
STONE = 'Color(0.07, 0.16, 0.19, 1)'   # far walls of the well
ADOBE = 'Color(0.55, 0.32, 0.27, 1)'   # houses of the remembered village
def scenery(group, props, ink=None):
    t.n(group, 'Node2D', z_index=-2)
    for i, (k, x, y) in enumerate(props):
        far = k in ('ARCH', 'PILLAR', 'BROKEN_PILLAR', 'HOUSE', 'RUIN')
        t.n(f'{k.title().replace("_", "")}{i}', 'Node2D', group, script=C+'prop.gd', position=v(x, y), kind=KINDS.index(k), **({'ink': ink, 'z_index': -1} if far and ink else {}))
scenery('Scenery', [
 ('ROCK',-150,460),('ROCK',1230,460),('ARCH',5700,460),('PILLAR',6480,240),('PILLAR',6820,240),('ROCK',8150,460),('ARCH',11620,460),
 ('PILLAR',12000,560),('PILLAR',12520,560),('ARCH',12760,560),('WELL',13780,370),('CITY',15400,374)], 'Color(0.09, 0.11, 0.17, 1)')
scenery('SceneryThen', [
 ('POST',120,460),('JAR',820,460),('PALM',1180,462),('HOUSE',1310,460),
 ('HOUSE',2420,460),('JAR',2600,460),('PALM',2900,462),('HOUSE',3060,460),('PALM',3440,462),('STALL',4010,460),
 ('HOUSE',4500,460),('STALL',4830,460),('HOUSE',5010,460),('PALM',5290,462),('JAR',4130,460),
 ('PALM',5880,462),('BANNER',6620,240),('HOUSE',7280,460),('CART',7900,280),
 ('HOUSE',9350,460),('JAR',9240,460),('PALM',9560,462),('STALL',10420,460),('HOUSE',10680,460),('PALM',11300,462),('BANNER',11700,460),
 ('PALM',13200,370),('HOUSE',13420,370),('PALM',14420,370)], ADOBE)
scenery('SceneryNow', [
 ('BONES',140,460),('RUIN',1310,460),('GRASS',1000,460),('RUIN',2420,460),('BONES',2620,460),('RUIN',3060,460),('GRASS',3980,460),
 ('RUIN',4500,460),('BONES',4850,460),('RUIN',5010,460),('RIBS',5880,470),('RUIN',7280,460),('BONES',7900,280),
 ('RUIN',9350,460),('BONES',9560,460),('RUIN',10680,460),('RIBS',11300,470),('BONES',12260,560),('RUIN',13420,370),('GRASS',13900,370)], STONE)

t.n('Shafts', 'Node2D')
WELL = 'Color(0.5, 0.86, 0.84, 0.4)'   # daylight from the well's mouth, always there
for n, x, y, w in [('Mouth',330,460,330.),('Hide',960,460,220.),('Fight',10930,460,330.),('Climb',13620,370,260.)]:
    t.n(n, 'Node2D', 'Shafts', script=G+'light/light_shaft.gd', position=v(x, y), width=w, sweep=0.0, sweep_period=9.0, color=WELL)
for n, x, y, w in [('Sun1',9890,460,300.),('Sun2',10160,460,300.),('Arena1',12330,560,460.),('Arena2',12760,560,420.),('Street',4650,460,420.)]:
    t.n(n, 'Node2D', 'Shafts', script=G+'light/era_shaft.gd', position=v(x, y), width=w, sweep=0.0, sweep_period=9.0)

t.n('Ramp', 'StaticBody2D', script=C+'ground.gd', position=v(0, 0), surface=pts((12760,560),(13080,372),(13120,370)))
t.n('Ground', 'Node2D')
GROUND = [
 [(-900,460),(-420,452),(-300,460),(1000,460),(1720,460)],
 [(2180,460),(3520,460)],
 [(3920,460),(6076,460)],
 [(6076,640),(6346,640)],                                  # the cistern's floor
 [(6346,240),(6900,240),(6902,460),(7630,460),(7632,280),(8010,280),(8012,460),(8260,460)],
 [(8580,460),(8700,460)],
 [(9205,460),(9760,460)],
 [(10280,460),(11840,460),(11842,560),(13100,560),(13102,370),(17400,370)],
]
for i, p in enumerate(GROUND):
    t.n(f'Ground{i+1}', 'StaticBody2D', 'Ground', script=C+'ground.gd', surface=pts(*p))
t.n('Edge', 'StaticBody2D', position=v(-420, 200))
t.n('Shape', 'CollisionShape2D', 'Edge', shape=t.r('RectangleShape2D', size=v(40, 900)))
t.n('Slabs', 'Node2D')
t.n('Gates', 'Node2D')
for i, (x, y) in enumerate(((11600,460),)):
    t.n(f'Gate{i+1}', 'StaticBody2D', 'Gates', script=G+'world/low_gate.gd', position=v(x, y))
t.n('Bridge', 'Node2D', script=G+'shadows/sand_bridge.gd', position=v(9760, 460), length=520.0, sag=12.0)

NOW, THEN = 0, 1
PLANKS, WALL, HEAP, SLAB = 0, 1, 2, 3
t.n('Blocks', 'Node2D')
for n, x, y, era, look, w, h in [
  ('Bridge1',1950,460,THEN,PLANKS,464,16),
  ('House',3200,250,THEN,WALL,44,210),                     # rung away, then rung back for the bridge behind it
  ('Bridge2',3720,460,THEN,PLANKS,404,16),
  ('HeapIn',4330,270,NOW,HEAP,120,190),('HeapOut',5120,270,NOW,HEAP,120,190),
  ('Loft',7690,70,THEN,WALL,44,210),                       # so the stone is pushed then and climbed now
  ('Walk',8420,460,THEN,PLANKS,324,16),
  ('Slab1',8850,455,NOW,SLAB,140,18),('Slab2',9065,455,NOW,SLAB,130,18)]:
    t.n(n, 'StaticBody2D', 'Blocks', script=G+'world/era_block.gd', position=v(x, y), era=era, look=look, size=v(w, h))
t.n('Raft', 'AnimatableBody2D', script=G+'world/era_raft.gd', position=v(6211, 560), now_y=560.0, then_y=238.0)
t.n('Stone', 'CharacterBody2D', script=G+'world/push_stone.gd', position=v(7180, 460), reach=v(40, 395))
t.n('Shape', 'CollisionShape2D', 'Stone', position=v(0, -46), shape=t.r('RectangleShape2D', size=v(92, 92)))
t.n('Bells', 'Node2D')
for n, x, y, hold in [('First',1540,460,0.),('Middle',2900,460,0.),('Behind',3380,460,0.),('Street',4200,460,6.5),('Street2',4720,460,6.5),('Cistern',5780,460,8.),
  ('Stone',7030,460,0.),('Walk',8180,460,5.),('Sun',9660,460,8.),('ArenaA',12190,560,8.),('ArenaB',12690,560,8.)]:
    t.n(n, 'Node2D', 'Bells', script=G+'world/memory_bell.gd', position=v(x, y), hold=hold)
t.n('Traces', 'Node2D')
for i, x, y in (('hide',960,460),('lesson',2745,460),('storm',5480,460),('fall',9420,460),('climb',13620,370)):
    t.n(i.title(), None, 'Traces', inst=G+'traces/trace_spot.tscn', position=v(x, y), trace_id=f'"{i}"')
def marks(group, spots):
    t.n(group, 'Node2D')
    for n, x, y in spots: t.n(n, 'Marker2D', group, position=v(x, y))
marks('Spawns', [('StreetA',4520,456),('StreetB',4860,456),('StreetC',4990,456),('Dark',11220,456),('Boss',12500,552)])
# Moving, adding or removing one of these needs a new SaveStore.VERSION.
marks('Checkpoints', [('Start',300,458),('Bell',1360,456),('Village',2280,456),('Street',4040,456),('Storm',5320,456),('Ledge',6460,236),('Loft',7800,276),('Bridge',9270,456),('Shore',10360,456),('Brink',11760,456),('Ridge',13240,366)])
marks('Hints', [('Hide',760,460),('Raft',5930,460),('Stone',6960,460),('Slab',8090,460)])
for n, x, y in (('Exit',13960,370),('ArenaLine',11960,560),('BellLine',1420,460),('StreetLine',4080,460)):
    t.n(n, 'Marker2D', position=v(x, y))
t.n('Caravan', 'Node2D', script=C+'caravan.gd', position=v(60000, 336), visible='false')
t.n('Kerem', 'Node2D', 'Caravan', script=RIG, position=v(215, 2), kind=1)
t.n('Foes', 'Node2D')
t.n('Waves', 'Node2D')
t.n('Holder', 'Node2D', script=G+'shadows/sand_holder.gd')
t.n('Rig', 'Node2D', 'Holder', script=RIG, kind=3)
t.n('Ghost', 'Node2D', script=RIG, kind=3, visible='false')
t.n('Other', 'Node2D', script=RIG, kind=8, visible='false')
t.n('Player', None, inst=G+'player/player.tscn', position=v(300, 458))
t.n('Camera', 'Camera2D', script='res://src/core/follow_camera.gd', process_callback=0)
t.n('Cutscenes', 'Node', script=G+'story/cutscene_player.gd')
t.w('src/chapters/chapter_3.tscn')
