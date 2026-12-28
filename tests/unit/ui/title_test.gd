extends GdUnitTestSuite
## The title offers a beginner the beginning only, and later what was reached.


func _title(save: SaveStore) -> Main:
	var main: Main = auto_free((load("res://src/main.tscn") as PackedScene).instantiate())
	save.path = "user://title_test_%d.json" % get_instance_id()
	save.store()
	main.save = save
	add_child(main)
	DirAccess.remove_absolute(save.path)
	return main


func _offered(main: Main) -> Array:
	return range(1, 7).filter(func(n: int) -> bool: return not (main.get_node("%%Chapter%d" % n) as Button).disabled)


func test_a_beginner_can_only_begin() -> void:
	var main := _title(SaveStore.new())
	assert_str((main.get_node("%NewGame") as Button).text).is_equal("Begin")
	assert_bool((main.get_node("%Continue") as Button).visible).is_false()
	assert_bool((main.get_node("%Chapters") as Button).visible).is_false()
	assert_bool((main.get_node("%ChapterList") as Control).visible).is_false()


func test_chapters_reached_can_be_played_again() -> void:
	var save := SaveStore.new()
	save.begin_chapter(3)
	var main := _title(save)
	assert_bool((main.get_node("%Chapters") as Button).visible).is_true()
	assert_array(_offered(main)).contains_exactly([1, 2, 3])


func test_the_other_chapters_show_locked_and_unnamed() -> void:
	var save := SaveStore.new()
	save.begin_chapter(3)
	var main := _title(save)
	for number: int in range(1, 7):
		var button := main.get_node("%%Chapter%d" % number) as Button
		assert_bool(button.visible).is_true()
		assert_bool(button.text.contains(":")).is_equal(number <= 3)


func test_starting_over_asks_once_more() -> void:
	var save := SaveStore.new()
	save.begin_chapter(3)
	var main := _title(save)
	(main.get_node("%NewGame") as Button).pressed.emit()
	assert_int(main.save.chapter).is_equal(3)
	assert_object(main.chapter).is_null()


func test_a_new_game_keeps_the_chapters_reached() -> void:
	var save := SaveStore.new()
	save.begin_chapter(5)
	save.clear()
	var again := SaveStore.new()
	again.from_dict(save.to_dict())
	assert_int(again.chapter).is_equal(1)
	assert_int(again.reached).is_equal(5)
