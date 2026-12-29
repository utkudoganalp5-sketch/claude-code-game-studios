extends GdUnitTestSuite
## Only a rolling body fits under a LowGate. Design: game-concept.md, Combat.


func test_the_gap_fits_a_roll_and_nobody_who_stands() -> void:
	var gate: LowGate = auto_free(LowGate.new())
	var hero := load("res://assets/data/player_tuning.tres") as PlayerTuning
	var husk: Susuz = auto_free((load("res://src/gameplay/enemies/susuz.tscn") as PackedScene).instantiate())
	assert_float(gate.gap).is_greater(hero.roll_height)
	assert_float(gate.gap).is_less((((husk.get_node("Shape") as CollisionShape2D).shape) as CapsuleShape2D).height)


func test_no_jump_clears_a_gate_or_a_husk() -> void:
	var gate: LowGate = auto_free(LowGate.new())
	var hero := load("res://assets/data/player_tuning.tres") as PlayerTuning
	var jump := hero.jump_velocity * hero.jump_velocity / (2.0 * hero.gravity)
	assert_float(gate.height).is_greater(jump)
	assert_float(Susuz.BODY_HEIGHT).is_greater(jump)
