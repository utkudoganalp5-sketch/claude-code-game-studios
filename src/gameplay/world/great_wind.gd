class_name GreatWind
extends GustZone
## The wind that takes names. While it blows it drives the hero back; whoever stands in the
## open too long is hurt. Behind a wall it is still. Design: chapter 4.

signal bitten(from: Vector2)

## Where a wall gives shelter: the x of each, relative to the node.
@export var walls: PackedFloat32Array = PackedFloat32Array()
## How far to the lee side of a wall the air is still.
@export var lee: float = 150.0
@export var push: float = 190.0
## Seconds in the open at full roar before it bites.
@export var patience: float = 1.3

var hero: Player
var _exposed: float = 0.0


func restart() -> void:
	super()
	_exposed = 0.0


## True where a wall keeps the wind off. It blows from the right, so shelter lies to the left.
func shelters(x: float) -> bool:
	for wall: float in walls:
		var gap := global_position.x + wall - x
		if gap > -30.0 and gap < lee:
			return true
	return false


func _physics_process(delta: float) -> void:
	super(delta)
	if hero == null:
		return
	var open := strength > 0.35 and holds(hero.global_position.x) and not shelters(hero.global_position.x)
	hero.wind = -push * strength if open else 0.0
	_exposed = _exposed + delta * strength if open else 0.0
	if _exposed > patience:
		_exposed = 0.0
		bitten.emit(hero.global_position + Vector2(200, 0))
