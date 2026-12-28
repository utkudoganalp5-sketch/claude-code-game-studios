class_name LookSteps
extends RefCounted
## How far the picture is worked out, in twelve steps, so each can be seen and measured alone.
## 1 uneven sand, 2 modelled figures, 3 litter, 4 relief, 5 materials, 6 shadows, 7 dark corners,
## 8 light from the sky, 9 air, 10 dust and sparks, 11 light that spills over, 12 film colours.
## Usage: if LookSteps.has(6): ...   Shaders read the same number as the global "look".

const ALL := 12

static var step: int = ALL:
	set(value):
		step = value
		RenderingServer.global_shader_parameter_set(&"look", float(value))


static func has(wanted: int) -> bool:
	return step >= wanted
