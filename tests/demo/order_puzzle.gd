extends DemoClip
## Shows a track that is read by the order its marks were made in. Clips: puzzle.

var _reader: TraceReader


func _initialize() -> void:
	call(OS.get_cmdline_user_args()[0])


func _on_patch(at: Vector2) -> Vector2:
	return _reader._patch.get_global_transform_with_canvas() * at


func _sweep() -> void:
	for y: int in [50, 130, 210, 290, 370]:
		for x: int in range(0, 720, 30):
			var from := Vector2(x if y % 160 == 50 else 720 - x, y)
			var to := from + Vector2(30.0 if y % 160 == 50 else -30.0, 0)
			_reader.sweep(from, to)
			point(_on_patch(to))
			await wait(0.03)
			if _reader.is_known():
				lift()
				return


func _pick(order: Array[int]) -> void:
	for i: int in order:
		point(_on_patch(_reader.trace.order[i]))
		await wait(0.45)
		_reader.pick(_reader.trace.order[i])
		await wait(0.5)
	lift()
	await wait(0.4)


func puzzle() -> void:
	await open(2, 1, Vector2(2080, 456))
	caption_aside()
	_reader = main._reader
	main.chapter.trace_wanted.emit(main.chapter._traces["trail"])
	await wait(0.4)
	action()
	say("5. Kumu süpür, izler ortaya çıksın")
	await wait(0.8)
	await _sweep()
	say("Üstte duran iz sonra gelmiştir")
	await wait(1.8)
	say("Önce yanlış sırayla deniyor: tekerlek en başta")
	await _pick([2, 0, 1])
	_reader._answer(0)
	say("Oyun neyin çeliştiğini söylüyor")
	await wait(3.6)
	_reader._look_again()
	say("Doğrusu: dizler, büyük ayaklar, tekerlek")
	await wait(0.8)
	await _pick([0, 1, 2])
	_reader._answer(0)
	say("Eli'ye ne olduğu ortaya çıkıyor")
	await wait(6.0)
	await done()
