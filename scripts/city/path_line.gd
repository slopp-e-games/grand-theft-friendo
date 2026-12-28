class_name PathLine
extends RefCounted
## A line on the ground (world X, Z) that something moves along by distance.

var points: PackedVector2Array
var length := 0.0
var _starts := PackedFloat32Array()  ## distance from the first point to each point


func _init(line: PackedVector2Array) -> void:
	points = line
	_starts.resize(line.size())
	for i in range(1, line.size()):
		length += line[i - 1].distance_to(line[i])
		_starts[i] = length


func at(distance: float) -> Vector2:
	if points.size() < 2:
		return points[0]
	var i := _segment(distance)
	var span := _starts[i + 1] - _starts[i]
	return points[i].lerp(points[i + 1], clampf((distance - _starts[i]) / span, 0.0, 1.0) if span > 0.0 else 0.0)


func direction(distance: float) -> Vector2:
	if points.size() < 2:
		return Vector2.DOWN
	var i := _segment(distance)
	return points[i].direction_to(points[i + 1])


func _segment(distance: float) -> int:
	return clampi(_starts.bsearch(distance) - 1, 0, points.size() - 2)
