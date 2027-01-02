class_name PlaceCity
extends Place3D
## What every place of the buried city shares: dusty evening light, the wind made visible, and wind shafts.

const DUSK := 0.30

var shutters: Array[WindShutter3D] = []
var strength: float = 0.0 ## of the wind, 0..1
var _wind := MeshInstance3D.new()


## Call first in build().
func city() -> void:
	camp.set_night(DUSK)
	var sheet := QuadMesh.new()
	sheet.size = Vector2(26, 5.2)
	_wind.mesh = sheet
	_wind.material_override = camp.dress_in("storm")
	_wind.visible = false
	camp.here.add_child(_wind)


func enter() -> void:
	screen.fade(0.0, 1.2)


func shutter(x: float, shaft: float, height: float, seconds: float, from: float = 0.0, always: bool = false) -> WindShutter3D:
	var s := WindShutter3D.new(self, x, shaft, height, seconds, always, from)
	add_child(s)
	shutters.append(s)
	return s


func restore(_from: float) -> void:
	for s: WindShutter3D in shutters:
		s.reset()


func tick(delta: float) -> void:
	clock += delta
	for s: WindShutter3D in shutters:
		s.tick(delta)
	_wind.visible = strength > 0.01
	_wind.position = Vector3(hero.position.x + 1.0, maxf(0.0, hero.position.y) * 0.8 + 2.3, 1.6)
	(_wind.material_override as ShaderMaterial).set_shader_parameter("strength", strength)
	sounds.storm(strength)


# --- the robot

func robot(p: Pilot) -> bool:
	return await robot_leaps(p)


## Jumps where the ground ends.
func robot_leaps(p: Pilot) -> bool:
	if not hero.grounded or hero.facing < 0.0 or hero.velocity.x < 2.0 or camp.course.floor_at(hero.position.x + 0.42, hero.position.y) > -5.0:
		return false
	p._move(1.0)
	await p._tap(&"jump", 0.45)
	return true


## Walks to a wheel and strikes it, then steps into the wind it lets out.
func robot_opens(p: Pilot, s: WindShutter3D) -> bool:
	if s.is_open() or hero.position.y > maxf(s.ground, 0.0 if s.ground > -2.0 else -9.0) + 0.5:
		return false
	var gap := s.x - 0.75 - hero.position.x
	if absf(gap) > 0.3:
		p._move(signf(gap) * (1.0 if absf(gap) > 1.2 else 0.5))
		await p._step()
		return true
	if hero.facing < 0.0:
		p._move(0.5)
		await p._step(0.05)
	p._move(0.0)
	await p._tap(&"attack")
	await p._step(0.35)
	return true


## Waits in the rising wind until it is high enough to step off.
func robot_rises(p: Pilot, s: WindShutter3D, to: float) -> bool:
	if not s.lifts(hero.position) or hero.position.y > to:
		return false
	var gap := s.shaft - hero.position.x
	p._move(signf(gap) * 0.5 if absf(gap) > 0.25 else 0.0)
	await p._step()
	return true
