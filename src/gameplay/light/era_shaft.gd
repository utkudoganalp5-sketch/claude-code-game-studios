class_name EraShaft
extends LightShaft
## Sun that shines only while the well remembers it.

var _open: bool = false


func _ready() -> void:
	super()
	add_to_group(&"era")
	modulate.a = 0.0


func set_era(memory: bool) -> void:
	_open = memory


func contains(point: Vector2) -> bool:
	return _open and super(point)


func _process(delta: float) -> void:
	super(delta)
	modulate.a = move_toward(modulate.a, float(_open), delta * 3.0)
