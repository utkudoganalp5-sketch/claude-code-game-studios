class_name OnScreen
extends RefCounted
## Whether something is close enough to the camera to be worth redrawing.
## Usage: if OnScreen.near(self): queue_redraw()

const REACH := 1250.0


static func near(node: Node2D) -> bool:
	if Engine.is_editor_hint():
		return true
	var camera := node.get_viewport().get_camera_2d()
	return camera == null or absf(node.global_position.x - camera.global_position.x) < REACH
