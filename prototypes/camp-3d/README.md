# Camp 3D (prototype, not for production)

Question: does the camp look better with real 3D models and light, seen from the side as today?

- `art/*.py` model everything with Blender's Python module (`pip install bpy==5.1.2`) and write `models/*.glb`.
- `src/` holds the light, sand that keeps tracks, wind, fire and the walk.
- Run it: open this folder in Godot 4.7 and play. Drag to walk; the button turns the camera.
