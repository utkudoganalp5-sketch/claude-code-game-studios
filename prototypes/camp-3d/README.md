# Camp 3D (prototype, not for production)

Question: do chapters 1 to 4 look and play better with real 3D models and light, seen from the side?

- Twelve places, loaded one at a time so the picture stays light: camp, well, rest, court by day; road, market, guard,
  weigh by night; bottom, street, lid, voice in the first well. At night only pools of moonlight count (`place_night.gd`), and brass mirrors (`mirror.gd`) move them.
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
- In the first well (`place_memory.gd`) bells switch between now and the memory. Models named `Then*` stand only in the
  memory, `Now*` only now (`era.gdshader`, `eras` in the place's `.json`), and night and day fade into each other.
- After a new place: `art/smooth_shade.py` on its shade picture (once), `art/voice_list.py` for the sounds to unpack
  ahead, and `create_shadow_meshes=false` in the model's import. `Camp3D.warm()` draws everything once behind black.
- The opening evening (`place_evening.gd`) stands in the well's world with finer sand; `sand_page.gd` lets a finger write in it and keeps the name in `user://name.cfg`, for later chapters. The robot writes SAM and keeps nothing.
- Chapter 4 (`place_gale`, `place_line`, `place_roofs`, `place_windgate`, `place_storm`) shares `place_city.gd`. `art/city.py` builds the buried city; `wind_shutter.gd` is the wind that lifts, `storm_front.gd` the wall that chases (it waits until the hero runs again after a fall).
