class_name ShadePlate
extends WeightGate
## A pressure stone that also feels the weight of the hero's loose shadow.

var shade: ShadowSelf


func _is_pressed() -> bool:
	return (hero.is_on_floor() and _on_stone(hero)) or (shade.is_solid() and _on_stone(shade))
