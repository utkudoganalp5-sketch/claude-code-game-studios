class_name PlaceNight
extends Place3D
## What every place of the night road shares: pools of moonlight, and mirrors that move them.

var mirrors: Array[Mirror3D] = []
var _still: Array[Vector3] = [] ## light that never moves


## A shaft of moonlight that stays where it is.
func moonlight(x: float, half: float) -> void:
	_still.append(Vector3(x, half, 1.0))
	Beam3D.new(camp, Vector3(x - 3.4, 9.0, -4.0), half * 0.7).lie(x, half, 0.75, half * 0.7)


func mirror(x: float, aims: Array[Vector2], waits: bool = false) -> Mirror3D:
	var m := Mirror3D.new(self, x, aims, waits)
	add_child(m)
	mirrors.append(m)
	return m


## How much light lies at x, leaving one mirror out.
func light_on(x: float, but: Mirror3D = null) -> float:
	var light := 0.0
	for p: Vector3 in _still:
		light = maxf(light, p.z if absf(x - p.x) < p.y else 0.0)
	for m: Mirror3D in mirrors:
		if m != but and absf(x - m.pool().x) < m.pool().y:
			light = maxf(light, m.power)
	return light


func tick(delta: float) -> void:
	clock += delta
	for m: Mirror3D in mirrors:
		m.tick(delta)
	var all := _still.duplicate()
	for m: Mirror3D in mirrors:
		all.append(m.pool())
	camp.set_pools(all)


func reset_mirrors() -> void:
	for m: Mirror3D in mirrors:
		m.turn_to(0)


# --- the robot

## Walks to a mirror and strikes it. Returns true while there is something to do.
func robot_turns(p: Pilot, m: Mirror3D, want: int) -> bool:
	if m.aim == want:
		return false
	var gap := m.x - 0.9 - hero.position.x
	if absf(gap) > 0.3:
		p._move(signf(gap) * (1.0 if absf(gap) > 1.2 else 0.5))
		await p._step()
		return true
	if hero.facing < 0.0:
		p._move(0.5)
		await p._step(0.05)
	p._move(0.0)
	await p._tap(&"attack")
	await p._step(0.7)
	return true
