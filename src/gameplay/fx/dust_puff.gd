class_name DustPuff
extends RefCounted
## Soft dust thrown up by a foot, a fall or a blow. It frees itself.
## Usage: DustPuff.make(world, at, 12, tint)

static var _soft: GradientTexture2D


static func make(parent: Node, at: Vector2, amount: int, tint: Color, spread: float = 14.0) -> void:
	var puff := CPUParticles2D.new()
	puff.texture = texture()
	puff.amount = amount
	puff.one_shot = true
	puff.explosiveness = 0.85
	puff.lifetime = 1.1
	puff.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	puff.emission_rect_extents = Vector2(spread, 2.0)
	puff.direction = Vector2(-0.4, -1.0)
	puff.spread = 70.0
	puff.initial_velocity_min = 12.0
	puff.initial_velocity_max = 48.0
	puff.gravity = Vector2(-26.0, -8.0)
	puff.damping_min = 20.0
	puff.damping_max = 40.0
	puff.scale_amount_min = 0.35
	puff.scale_amount_max = 0.9
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 1.0))
	puff.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, tint)
	fade.set_color(1, Color(tint, 0.0))
	puff.color_ramp = fade
	puff.z_index = 3
	parent.add_child(puff)
	puff.global_position = at
	puff.emitting = true
	puff.finished.connect(puff.queue_free)


## Bright splinters where the staff meets metal, glass or stone.
static func sparks(parent: Node, at: Vector2, way: float) -> void:
	var burst := CPUParticles2D.new()
	burst.amount = 14
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.lifetime = 0.5
	burst.direction = Vector2(-way, -0.8)
	burst.spread = 55.0
	burst.initial_velocity_min = 90.0
	burst.initial_velocity_max = 260.0
	burst.gravity = Vector2(0, 700)
	burst.scale_amount_min = 1.2
	burst.scale_amount_max = 2.8
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 0.9, 0.65))
	fade.set_color(1, Color(1.0, 0.45, 0.15, 0.0))
	burst.color_ramp = fade
	burst.z_index = 3
	parent.add_child(burst)
	burst.global_position = at
	burst.emitting = true
	burst.finished.connect(burst.queue_free)


## A round, soft spot, made once and shared.
static func texture() -> GradientTexture2D:
	if _soft == null:
		_soft = GradientTexture2D.new()
		_soft.width = 48
		_soft.height = 48
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
		var ramp := Gradient.new()
		ramp.set_color(0, Color(1, 1, 1, 0.55))
		ramp.set_color(1, Color(1, 1, 1, 0.0))
		_soft.gradient = ramp
	return _soft
