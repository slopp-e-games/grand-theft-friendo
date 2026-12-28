class_name StreetClaims
extends RefCounted
## Who is using each junction right now: cars claim a turn before they enter it, people claim a crossing before they
## step off the curb. Traffic and the crowd share one of these, so neither walks or drives into the other.

## Where everyone on foot is, world X and Z; the crowd keeps it current. Who waits for a car to pass is at INF: a car
## that waits for them in turn would wait for ever.
var people := PackedVector2Array()

var _city: CityData
var _turns := {}  ## Vector2i(node, movement) -> cars on it
var _crossings := {}  ## Vector2i(node, crosswalk) -> people on it


func _init(city: CityData) -> void:
	_city = city


func can_turn(turn: MovementData) -> bool:
	for other in turn.conflicts:
		if _turns.has(Vector2i(turn.node_id, other)):
			return false
	for i in range(0, turn.remote_conflicts.size(), 2):
		if _turns.has(Vector2i(turn.remote_conflicts[i], turn.remote_conflicts[i + 1])):
			return false
	for crossing in turn.crosswalk_ids:
		if _crossings.has(Vector2i(turn.node_id, crossing)):
			return false
	return true


func take_turn(turn: MovementData) -> void:
	_add(_turns, Vector2i(turn.node_id, turn.id), 1)


func leave_turn(turn: MovementData) -> void:
	_add(_turns, Vector2i(turn.node_id, turn.id), -1)


func can_cross(node: int, crossing: int) -> bool:
	var junction: JunctionData = _city.junction_at(node)
	for turn: int in (junction.crosswalks[crossing] as CrosswalkData).movement_ids:
		if _turns.has(Vector2i(node, turn)):
			return false
	return true


func start_crossing(node: int, crossing: int) -> void:
	_add(_crossings, Vector2i(node, crossing), 1)


func end_crossing(node: int, crossing: int) -> void:
	_add(_crossings, Vector2i(node, crossing), -1)


static func _add(counts: Dictionary, key: Vector2i, change: int) -> void:
	var count: int = counts.get(key, 0) + change
	if count > 0:
		counts[key] = count
	else:
		counts.erase(key)
