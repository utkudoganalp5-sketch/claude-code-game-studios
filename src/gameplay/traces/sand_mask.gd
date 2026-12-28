class_name SandMask
extends RefCounted
## Where the sand has been swept away, as a small grid: 0 covered, 255 bare.
## Usage: mask.sweep(from, to, radius); if mask.bare_share(marks) >= 0.8: ...

## How uneven the edge is that the wind leaves, in patch units.
const RAGGED := 34.0

var size: Vector2i
var cell: float
var bytes: PackedByteArray


func _init(patch: Vector2, cell_size: float) -> void:
	cell = cell_size
	size = Vector2i((patch / cell_size).ceil())
	bytes.resize(size.x * size.y)


## Clears a groove from one point to another, in patch units.
func sweep(from: Vector2, to: Vector2, radius: float) -> void:
	var steps := maxi(1, ceili(from.distance_to(to) / (radius * 0.4)))
	for i: int in steps + 1:
		_stamp(from.lerp(to, i / float(steps)), radius, 255)


## Wind lays sand back over a spot.
func cover(at: Vector2, radius: float) -> void:
	_stamp(at, radius, 0)


## Wind bares the sand on both sides of x, from one reach to a farther one, with a ragged edge.
func blow(x: float, before: float, now: float) -> void:
	for row: int in size.y:
		var uneven := RAGGED * (0.65 * sin(row * 0.17) + 0.35 * sin(row * 0.61))
		var near := maxf(0.0, before + uneven) if before > 0.0 else 0.0 # nothing is left where it starts
		var far := maxf(0.0, now + uneven)
		for side: Vector2 in [Vector2(x - far, x - near), Vector2(x + near, x + far)]:
			for column: int in range(maxi(0, floori(side.x / cell)), mini(size.x, ceili(side.y / cell) + 1)):
				bytes[row * size.x + column] = 255


func is_bare(at: Vector2) -> bool:
	var spot := Vector2i(at / cell)
	return Rect2i(Vector2i.ZERO, size).has_point(spot) and bytes[spot.y * size.x + spot.x] > 127


## The share of the points that lie bare, 0..1.
func bare_share(points: PackedVector2Array) -> float:
	if points.is_empty():
		return 1.0
	var bare := 0
	for point: Vector2 in points:
		bare += int(is_bare(point))
	return bare / float(points.size())


func _stamp(at: Vector2, radius: float, value: int) -> void:
	var centre := at / cell
	var reach := radius / cell
	for y: int in range(maxi(0, floori(centre.y - reach)), mini(size.y, ceili(centre.y + reach) + 1)):
		var half := sqrt(maxf(0.0, reach * reach - (y - centre.y) * (y - centre.y)))
		for x: int in range(maxi(0, ceili(centre.x - half)), mini(size.x, floori(centre.x + half) + 1)):
			bytes[y * size.x + x] = value
