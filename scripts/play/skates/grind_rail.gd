class_name GrindRail
extends RefCounted
## A line to grind along: a rail, a pipe, a cable, the edge of a deck. Owns: where it runs, by distance from its
## start. It holds no look and no collision: whoever puts a rail in the world draws it and gives its line here.

## World points, in order. A loop does not repeat its first point.
var points: PackedVector3Array
var closed := false
## Metres, all the way.
var length := 0.0
## How far along each point is; for a loop one more, the way back to the first.
var _reached := PackedFloat32Array()


## A rail through `line`, in world metres. `is_closed` joins the last point to the first.
func _init(line: PackedVector3Array, is_closed := false) -> void:
	assert(line.size() >= 2)
	points = line
	closed = is_closed
	_reached.append(0.0)
	for i in range(1, points.size() + (1 if closed else 0)):
		length += points[i - 1].distance_to(points[i % points.size()])
		_reached.append(length)


## The place `along` metres from the start. Round and round on a loop; else held to the ends.
func at(along: float) -> Vector3:
	var i := _piece(along)
	var into := (_held(along) - _reached[i]) / maxf(_reached[i + 1] - _reached[i], 0.0001)
	return points[i].lerp(points[(i + 1) % points.size()], into)


## Which way it runs there, 1 long. Turned smoothly through a bend, from half a metre before to half a metre after.
func way(along: float) -> Vector3:
	var here := at(along + 0.5) - at(along - 0.5)
	if here.length_squared() < 0.0001:
		var i := _piece(along)
		here = points[(i + 1) % points.size()] - points[i]
	return here.normalized()


## How far along the place is that is nearest to `place`.
func nearest(place: Vector3) -> float:
	var best := INF
	var along := 0.0
	for i in _reached.size() - 1:
		var from := points[i]
		var to := points[(i + 1) % points.size()]
		var on := Geometry3D.get_closest_point_to_segment(place, from, to)
		var off := on.distance_squared_to(place)
		if off < best:
			best = off
			along = _reached[i] + from.distance_to(on)
	return along


## Whether `along` is still on it. A loop has no end.
func has(along: float) -> bool:
	return closed or along >= 0.0 and along <= length


## The box around it.
func box() -> AABB:
	var out := AABB(points[0], Vector3.ZERO)
	for point in points:
		out = out.expand(point)
	return out


## `along` brought back onto the rail.
func _held(along: float) -> float:
	return fposmod(along, length) if closed else clampf(along, 0.0, length)


## Which straight piece `along` falls on.
func _piece(along: float) -> int:
	return clampi(_reached.bsearch(_held(along), false) - 1, 0, _reached.size() - 2)
