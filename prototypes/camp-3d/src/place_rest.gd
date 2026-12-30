class_name PlaceRest
extends Place3D
## Where the caravan rested: what Eli sold, the gate he held, the sleepers under the wind, and his run.

const HOWL := Vector2(16.2, 31.6)
const CALM := 4.6
const BLOW := 4.4

var gate: WeightGate3D
var strength: float = 0.0
var guards: Array[Husk3D] = []
var _wind := MeshInstance3D.new()


func build() -> void:
	gate = WeightGate3D.new(camp, sounds, 9.55, 13.2)
	for at: float in [19.2, 24.2, 29.0]:
		story.meet(camp.add_foe(Vector2(at, 0)))
	for at: float in [36.8, 38.6]:
		var foe := story.meet(camp.add_foe(Vector2(at, 0)))
		foe.restless = true
		guards.append(foe)
	var sheet := QuadMesh.new()
	sheet.size = Vector2(26, 4.6)
	_wind.mesh = sheet
	_wind.material_override = camp.dress_in("storm")
	_wind.position = Vector3(24, 2.0, 1.6)
	camp.here.add_child(_wind)


func enter() -> void:
	screen.fade(0.0, 1.2)


func restore(from: float) -> void:
	if from < 13.0:
		gate.reset()
		if story.is_read("plate"):
			_hold()
	if from > 30.0 and story.is_read("lure"):
		for g: Husk3D in guards:
			g.restless = true
		_run_again()


func _hold() -> void:
	echo.appear(7.4, 1.0)
	echo.walk_to(9.5, 1.3)
	echo.holds = true


## Where the drifting shadow is, some seconds from now.
func cloud_at(ahead: float) -> float:
	return 9.6 + 5.0 * sin((clock + ahead) * TAU / 11.0)


## The wind at a moment: 0 in the calm, 1 at full roar.
func howl_at(ahead: float) -> float:
	var at := fmod(clock + ahead, CALM + BLOW)
	return clampf(minf((at - CALM) / 0.8, (CALM + BLOW - at) / 0.8), 0.0, 1.0)


func hearing() -> float:
	return 0.0 if strength > 0.3 and _in_wind() else 1.0


func _in_wind() -> bool:
	return hero.position.x > HOWL.x - 1.5 and hero.position.x < HOWL.y + 1.0


func tick(delta: float) -> void:
	clock += delta
	gate.tick(delta)
	if story.is_read("plate") and hero.position.x < 14.5:
		camp.set_cloud(cloud_at(0.0), 1.1)
	elif camp.course.cloud.y > 0.0:
		camp.set_cloud(-999.0, 0.0)
		echo.vanish()
	strength = move_toward(strength, howl_at(0.0) if _in_wind() else 0.0, delta * 1.6)
	_wind.visible = strength > 0.01
	_wind.position.x = hero.position.x + 2.0
	(_wind.material_override as ShaderMaterial).set_shader_parameter("strength", strength)
	sounds.storm(strength)
	if hero.position.x > 34.3 and not story.is_read("lure") and story.once("bar"):
		story.hint("unread")


func answered(id: String) -> void:
	match id:
		"caravan":
			await _deal()
			story.scene(false)
		"plate":
			clock = 5.5
			_hold()
			camp.shot(Vector3(11.2, 2.3, 12.0), Vector3(11.2, 1.5, 0), 1.4)
			await wait(3.2)
			story.scene(false)
			story.hint("gate")
		"lure":
			_run_again()
			camp.shot(Vector3(34.4, 2.4, 12.4), Vector3(34.4, 1.3, 0), 1.2)
			await wait(1.6)
			story.scene(false)
			story.hint("pass")


func _run_again() -> void:
	echo.appear(35.3, -1.0, 1.15)
	await wait(1.1)
	sounds.cue(&"whisper")
	for g: Husk3D in guards:
		if g.can_be_hit():
			g.bait = echo
	echo.walk_to(24.0, 2.6)
	await echo.arrived
	echo.vanish()


## The bargain: the merchant wants no money.
func _deal() -> void:
	var merchant := camp.prop("Merchant", true)
	var look := merchant.material_override as ShaderMaterial
	merchant.position = Vector3(1.45, 0, 0)
	merchant.rotation.y = PI
	var his := camp.shade(merchant, 0.0)
	look.set_shader_parameter("gone", 1.0)
	echo.appear(-0.15, 1.0)
	create_tween().tween_method(func(k: float) -> void: look.set_shader_parameter("gone", k), 1.0, 0.0, 1.6)
	camp.shot(Vector3(0.7, 1.55, 6.0), Vector3(0.65, 0.95, 0), 1.6)
	await wait(1.7)
	await say("Please, sir. My brother's burning up. He won't wake. I need medicine!", "Eli")
	await say("Medicine? Oh, I have medicine, little one. But everything has a price.", "The merchant")
	await say("But I don't have any money. I don't have anything!", "Eli")
	camp.shot(Vector3(0.4, 2.3, 4.4), Vector3(0.45, 0.45, 0.5), 3.2)
	await say("Money? No, no. I don't want your money.", "The merchant")
	await say("The merchant wasn't looking at Eli. He was looking at his shadow.")
	sounds.cue(&"pull")
	create_tween().tween_property(echo, "dark", 0.0, 2.6)
	var dust := create_tween()
	for i: int in 6:
		dust.tween_callback(func() -> void: camp.puff(Vector3(0.1 + i * 0.2, 0, 0.5 + i * 0.05), 0.6))
		dust.tween_interval(0.35)
	await say("And so Eli sold his shadow, for the medicine that saved your life.")
	echo.vanish()
	create_tween().tween_method(func(k: float) -> void:
		look.set_shader_parameter("gone", k)
		his.set_shader_parameter("dark", 0.6 * (1.0 - k)), 0.0, 1.0, 1.4)
	camp.shot(hero.position + Vector3(1.4, 1.5, 4.6), hero.position + Vector3(0.2, 1.1, 0), 1.6)
	await say("His shadow... He sold his shadow. For me.", "You")
	merchant.queue_free()
