class_name RailMap
extends RefCounted
## Every rail of the place being played in, and which one somebody in the air is about to land on. Owns: the
## rules of catching, so that nobody is caught by a rail they did not mean: they must be coming down onto it,
## roughly the way it runs.

## Metres aside, over and under the feet's path that a rail still catches.
const ASIDE := 0.9
## Further aside than that, but no more than this, whoever is on the way to a rail is helped onto it.
const HELPED := 1.8
const OVER := 0.35
const UNDER := 0.35
## The most that the way of going may differ from the rail's.
const ACROSS := deg_to_rad(65.0)
## Rails are looked up by squares of this many metres.
const SQUARE := 16.0

var rails: Array[GrindRail] = []
var _squares: Dictionary[Vector2i, Array] = {}


## A rail that can be caught.
class Catch:
	extends RefCounted
	var rail: GrindRail
	## Metres from the rail's start.
	var along := 0.0
	## 1 the way the rail runs, -1 against it.
	var heading := 1.0
	## Seconds until the feet are there; 0 for now.
	var seconds := 0.0


## Puts a rail in the world.
func add(rail: GrindRail) -> void:
	rails.append(rail)
	var around := rail.box().grow(HELPED)
	var low := _square_of(around.position)
	var high := _square_of(around.end)
	for x in range(low.x, high.x + 1):
		for z in range(low.y, high.y + 1):
			(_squares.get_or_add(Vector2i(x, z), []) as Array).append(rail)


## Takes a rail out.
func remove(rail: GrindRail) -> void:
	rails.erase(rail)
	for square: Array in _squares.values():
		square.erase(rail)


## The rail that feet moving from `from` to `to` land on, or null. `but` is one just left, which does not count.
func catch_between(from: Vector3, to: Vector3, but: GrindRail = null, within := ASIDE) -> Catch:
	var going := to - from
	var level := Vector2(going.x, going.z)
	if going.y > 0.02 or level.length_squared() < 0.0001:
		return null
	var best: Catch = null
	var nearest := INF
	for rail: GrindRail in _near(from, to):
		if rail == but:
			continue
		var along := rail.nearest(to)
		var on := rail.at(along)
		var way := rail.way(along)
		var turn := absf(level.angle_to(Vector2(way.x, way.z)))
		if minf(turn, PI - turn) > ACROSS:
			continue
		# The feet pass it in this step: they were over it and now they are at it or below.
		if from.y < on.y - UNDER or to.y > on.y + OVER:
			continue
		var aside := Vector2(on.x - to.x, on.z - to.z).length()
		if aside > within or aside >= nearest:
			continue
		nearest = aside
		best = Catch.new()
		best.rail = rail
		best.along = along
		best.heading = 1.0 if turn <= PI * 0.5 else -1.0
	return best


## The rail that somebody in the air is on the way to, falling by `gravity`, or null. Looks a little over a second on.
func on_the_way(from: Vector3, velocity: Vector3, gravity: float, but: GrindRail = null) -> Catch:
	const STEP := 0.07
	const STEPS := 17
	var at := from
	for i in STEPS:
		var seconds := STEP * (i + 1)
		var next := from + velocity * seconds + Vector3.DOWN * gravity * seconds * seconds * 0.5
		var found := catch_between(at, next, but, HELPED)
		if found != null:
			found.seconds = seconds
			return found
		at = next
	return null


## The rails in the squares that a step passes.
func _near(from: Vector3, to: Vector3) -> Array:
	var here: Array = _squares.get(_square_of(from), [])
	var there: Array = _squares.get(_square_of(to), [])
	return here if here == there else here + there.filter(func(rail: GrindRail) -> bool: return not here.has(rail))


## The square a place is in.
func _square_of(place: Vector3) -> Vector2i:
	return Vector2i(floori(place.x / SQUARE), floori(place.z / SQUARE))
