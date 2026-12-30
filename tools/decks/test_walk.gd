extends SceneTree
## Walks every way between the Decks' levels and says whether each one gets there. Without a window:
##
##   godot --headless --fixed-fps 60 --script res://tools/decks/test_walk.gd -- online=false
##
## Ends with code 0 when all of them do. The scripts are loaded by path: a main script runs before the game's names.

const LIMIT := 150.0  ## seconds of walking before a way counts as blocked
const HIGH_ENOUGH := 0.3  ## metres off the level it should end on

var _place: Node3D
var _route: RefCounted
var _ways: Array[Dictionary] = []
var _now := -1
var _seconds := 0.0
var _failed := 0


## Starts the block.
func _initialize() -> void:
	_place = (load("res://scenes/decks.tscn") as PackedScene).instantiate()
	root.add_child(_place)
	_place.finished.connect(_begin, CONNECT_DEFERRED)


## The ways to walk: where from, by which places, and how high the last one is.
func _begin() -> void:
	var coil: Array[Vector3] = [Vector3(-9, 0, -87)]
	for i in 33:
		coil.append(Vector3(sin(i * TAU / 16.0) * 13.0, 0, -100.0 + cos(i * TAU / 16.0) * 13.0))
	var coil_up := coil.slice(1)
	_ways = [
		{"name": "stairs in the alley, old street to deck", "from": Vector3(-8, 0.2, 14), "height": 14.0,
				"places": [Vector3(-8.2, 0, 4.2), Vector3(-19, 0, 5.3), Vector3(-32.6, 0, 5.3), Vector3(-32.6, 0, 3.1), Vector3(-18.5, 0, 3.1), Vector3(-18, 0, 20)]},
		{"name": "the Coil, old street to deck", "from": Vector3(-9, 0.2, -80), "height": 14.0, "places": coil + [Vector3(0, 0, -80)] as Array[Vector3]},
		{"name": "the Coil, deck to fast road", "from": Vector3(-2, 14.2, -81), "height": 28.0, "places": coil_up + [Vector3(0, 0, -78)] as Array[Vector3]},
		{"name": "stair tower, deck to fast road", "from": Vector3(-34, 14.3, -56.6), "height": 28.0,
				"places": _tower_steps()},
		{"name": "along the old street, end to end", "from": Vector3(8.3, 0.3, 90), "height": 0.15, "places": [Vector3(8.3, 0, -62)]},
		{"name": "around the opening on the deck", "from": Vector3(-7.9, 14.3, 40), "height": 14.15,
				"places": [Vector3(-7.9, 0, -19), Vector3(7.9, 0, -19), Vector3(7.9, 0, 39)]},
		{"name": "along the fast road", "from": Vector3(-12, 28.1, -64), "height": 28.0, "places": [Vector3(-60, 0, -64), Vector3(-10, 0, -64)]},
	]
	_route = load("res://tools/decks/route.gd").new(_place.get_node(^"Play").walker)
	_route.running = true
	_next()


## Four flights, there and back.
func _tower_steps() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for flight in 4:
		var lane := -57.4 + (0.775 if flight % 2 == 0 else -0.775)
		var from := -30.6 if flight % 2 == 0 else -23.4
		out.append(Vector3(from, 0, lane))
		out.append(Vector3(-54.0 - from, 0, lane))
	out.append_array([Vector3(-30.6, 0, -59.7), Vector3(-27, 0, -59.7), Vector3(-27, 0, -64)])
	return out


## Puts the character at the start of the next way.
func _next() -> void:
	_now += 1
	_seconds = 0.0
	if _now >= _ways.size():
		print("%d of %d ways work" % [_ways.size() - _failed, _ways.size()])  # 7 of 7 ways work
		quit(1 if _failed > 0 else 0)
		return
	if not _route.walker.stand_at(_ways[_now]["from"], 1.0):
		print("no room to stand at the start of: %s" % _ways[_now]["name"])  # no room to stand at the start of: the Coil, deck to fast road
	_route._places.clear()
	_route.go(Array(_ways[_now]["places"], TYPE_VECTOR3, &"", null))


## One step of walking.
func _physics_process(delta: float) -> bool:
	if _route == null or _now >= _ways.size():
		return false
	_seconds += delta
	_route.step(delta)
	if _route.is_there() or _seconds > LIMIT:
		var at: Vector3 = _route.walker.global_position
		var ok: bool = _route.is_there() and absf(at.y - _ways[_now]["height"]) < HIGH_ENOUGH
		_failed += 0 if ok else 1
		print("%s: %s, %.0f s, ends at %s" % ["ok" if ok else "BLOCKED", _ways[_now]["name"], _seconds, at.snappedf(0.1)])  # ok: the Coil, deck to fast road, 41 s, ends at (0.0, 28.0, -78.0)
		_next()
	return false
