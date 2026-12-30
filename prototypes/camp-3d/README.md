# Camp 3D (prototype, not for production)

Question: does the start of chapter 1 look and play better with real 3D models and light, seen from the side?

- `art/*.py` model everything with Blender's Python module (`pip install bpy==5.1.2`) and write `models/`.
  `camp.py` also bakes the sun: `shade.png` for the sand, `path.json` for what is solid and where a body stands in the sun.
- `src/camp.gd` the scene and camera, `src/story.gd` what happens and the screen, `src/figure.gd` the body that
  `hero.gd`, `husk.gd` and `echo.gd` share, `src/course.gd` the way through.
- `susuz_brain.gd`, `susuz_tuning.gd`, `touch_controls.gd` and `input_actions.gd` are copies from the game.
- Run it: open this folder in Godot 4.7 and play. "Watch it play" starts the robot (`src/pilot.gd`); a touch takes over.
- `src/shot.gd` plays it through and takes stills, `src/film.gd` films it.
