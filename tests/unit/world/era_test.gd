extends GdUnitTestSuite
## What stands in the memory, what stands now, and the bell that turns the time.


func _block(era: EraBlock.Era) -> EraBlock:
	var block: EraBlock = auto_free(EraBlock.new())
	block.era = era
	add_child(block)
	return block


func test_block_of_the_memory_stands_only_there() -> void:
	var block := _block(EraBlock.Era.THEN)
	assert_bool(block.is_here).is_false()
	block.set_era(true)
	assert_bool(block.is_here).is_true()


func test_block_of_now_is_gone_in_the_memory() -> void:
	var block := _block(EraBlock.Era.NOW)
	assert_bool(block.is_here).is_true()
	block.set_era(true)
	assert_bool(block.is_here).is_false()


func test_shaft_lights_only_in_the_memory() -> void:
	var shaft: EraShaft = auto_free(EraShaft.new())
	add_child(shaft)
	assert_bool(shaft.contains(Vector2(0, -20))).is_false()
	shaft.set_era(true)
	assert_bool(shaft.contains(Vector2(0, -20))).is_true()


func test_bell_tells_that_it_was_struck() -> void:
	var bell: MemoryBell = auto_free(MemoryBell.new())
	add_child(bell)
	var heard: Array[MemoryBell] = []
	bell.rung.connect(func(which: MemoryBell) -> void: heard.append(which))
	bell.strike(Vector2(-40, 0))
	assert_array(heard).contains_exactly([bell])


func test_susuz_who_remembers_cannot_be_hit_or_woken() -> void:
	var foe := (load("res://src/gameplay/enemies/susuz.tscn") as PackedScene).instantiate() as Susuz
	auto_free(foe)
	add_child(foe)
	foe.remember(true)
	assert_bool(foe.can_be_hit()).is_false()
	foe.remember(false)
	assert_bool(foe.can_be_hit()).is_true()
