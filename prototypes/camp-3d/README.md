# Camp 3D (prototype, not for production)

Question: do chapters 1 and 2 look and play better with real 3D models and light, seen from the side?

- Eight places, loaded one at a time so the picture stays light: camp, well, rest, court by day; road, market, guard,
  weigh by night. At night only pools of moonlight count (`place_night.gd`), and brass mirrors (`mirror.gd`) move them.
- `art/*.py` model everything with Blender's Python module (`pip install bpy==5.1.2`) and write `models/`: a world
  (`camp.glb`), its baked shade for the sand (`camp_shade.png`), and what is solid or sunlit (`camp.json`).
  `props.py` and `props_night.py` make the things that move. `chapter_data.py` writes `data/chapter.json`: tracks, clues, hints, checkpoints.
- `src/camp.gd` puts up a place and moves the camera. `src/story.gd` runs the chapter, `src/screen.gd` draws words,
  hints and menus, and `src/place_*.gd` holds what is special about each place.
- `src/figure.gd` is the body that `hero.gd`, `husk.gd`, `giant.gd` and `echo.gd` share; `src/course.gd` the way through.
- `susuz_brain.gd`, `susuz_tuning.gd`, `touch_controls.gd` and `input_actions.gd` are copies from the game.
- Run it: open this folder in Godot 4.7 and play. "Watch it play" starts the robot (`src/pilot.gd`); a touch takes over.
- `src/shot.gd` plays it through and takes stills, `src/film.gd` films one place, and `src/check.gd` tries what the
  robot never does: wrong answers, falls, shut gates, dying, saving, pausing (argument: any place but camp).
- `src/check_away.gd` tries a phone call, power saving and a slow chip. `art/skins.py` draws the stone and cloth tiles.
- Left out against the 2D chapter: the opening where the player writes the name in the sand.
