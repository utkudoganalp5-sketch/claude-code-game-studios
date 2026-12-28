"""Writes src/ui/title_stage.tscn, the picture behind the title. Run: python3 tools/level/title_layout.py"""
import sys; from pathlib import Path; sys.path.insert(0, str(Path(__file__).parent))
from scene_writer import *

t = T()
t.n('TitleStage', 'Node2D', script='res://src/ui/title_stage.gd', position=v(700, 460))
t.n('Ground', 'StaticBody2D', script=C+'ground.gd', surface=pts((-1500, -14), (-700, -6), (-420, 0), (1500, 0)), z_index=-1)
for n, k, x in (('Tent', 0, -430), ('Fire', 1, -190), ('Jar', 2, -300)):
    t.n(n, 'Node2D', script=C+'prop.gd', position=v(x, 0), kind=k, z_index=-2)
t.n('Hero', 'Node2D', script=RIG, position=v(-60, 2))
t.n('Eli', 'Node2D', script=RIG, position=v(20, 2), kind=1, visible='false')
t.n('Camera', 'Camera2D', position=v(0, -64), zoom=v(1.4, 1.4))
t.w('src/ui/title_stage.tscn')
