class_name SandBurst
extends RefCounted
## Grains of sand falling off something that forms or crumbles.
## Usage: SandBurst.make(self, offset, extents, 80)


## Adds one burst under a parent and starts it; free it on its finished signal.
static func make(parent: Node, at: Vector2, extents: Vector2, amount: int) -> CPUParticles2D:
	var grains := CPUParticles2D.new()
	grains.position = at
	grains.amount = amount
	grains.one_shot = true
	grains.explosiveness = 0.55
	grains.lifetime = 1.4
	grains.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	grains.emission_rect_extents = extents
	grains.direction = Vector2(-1.0, -0.6)
	grains.spread = 60.0
	grains.initial_velocity_min = 20.0
	grains.initial_velocity_max = 90.0
	grains.gravity = Vector2(-60.0, 260.0)
	grains.scale_amount_min = 1.5
	grains.scale_amount_max = 4.0
	grains.color = Color(1.0, 0.82, 0.5, 0.9)
	parent.add_child(grains)
	grains.emitting = true
	return grains
