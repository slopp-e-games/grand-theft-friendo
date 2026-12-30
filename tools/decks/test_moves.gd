extends Node
## Tries the Decks by the faster ways to get about, and says whether each got there. Without a window:
##
##   godot --headless --fixed-fps 60 res://tools/decks/test_moves.tscn -- online=false
##
## Up from the old street on skates, along the pipes and out over the edge of the opening, on either side; then off a
## roof with the wingsuit and down onto something solid. Ends with code 0 when all of them do.

const Parts := preload("res://tools/skates/parts.gd")
const LIMIT := 40.0  ## seconds for one of them
const ROOF := Vector3(-24.0, 0.0, -35.0)  ## a tower's; how high it is, a ray finds

@onready var _place: DecksBlock = $Decks
@onready var _play: CityPlay = $Decks/Play

var _failed := 0


## Waits for the block.
func _ready() -> void:
	_place.finished.connect(_try_all, CONNECT_DEFERRED)


## One after the other.
func _try_all() -> void:
	_play.walker.set_physics_process(false)
	# the jam is not what is tried here, and a car may stand where one gets on
	for lane in _place.traffic.lanes:
		lane.process_mode = Node.PROCESS_MODE_DISABLED
		for car in lane.get_children():
			if car is CollisionObject3D:
				car.collision_layer = 0
	await _skate_up(1.0)
	await _skate_up(-1.0)
	await _drop()
	get_tree().quit(1 if _failed > 0 else 0)


## From the end of the street along the three pipes of one side, up to the rail around the opening.
func _skate_up(side: float) -> void:
	var pipes: Array = DecksPlan.pipes().filter(func(line: PackedVector3Array) -> bool: return line[0].x * side > 0.0 and (line[1].z - line[0].z) * side > 0.0)
	var climb: PackedVector3Array = DecksPlan.climbing_pipes().filter(func(line: PackedVector3Array) -> bool: return line[0].x * side > 0.0)[0]
	var way := Vector3(0, 0, side)
	_play.walker.global_position = Vector3(pipes[0][0].x, 0.1, pipes[0][0].z) - way * 14.0
	_play.walker.velocity = Vector3.ZERO
	_play.walker.face(way)
	var run := Parts.new(_play.walker, _play.traversal, _play.spray)
	for i in 10:
		await get_tree().physics_frame
		_play.walker.walk(Vector3.ZERO, false, 1.0 / 60.0)
	_play.traversal.press(&"skates")
	var ahead := func(far: float) -> Vector3: return Vector3(pipes[0][0].x, 0, far * side + DecksPlan.OPENING.get_center().y)
	var is_past := func(place: Vector3, before: float) -> bool: return (_play.walker.global_position - place).dot(way) > -before
	var on_rail := func() -> bool: return run.is_on(SkateMotion.On.RAIL)
	run.add(ahead.call(0.0), &"", is_past.bind(pipes[0][0], 2.5))
	run.add(ahead.call(0.0), &"jump", on_rail)
	for line: PackedVector3Array in pipes:
		run.add(Parts.STRAIGHT, &"", is_past.bind(line[-1], 0.4))
		run.add(Parts.STRAIGHT, &"jump", func() -> bool: return not on_rail.call())
		run.add(Parts.STRAIGHT, &"", on_rail)
	run.add(Parts.STRAIGHT, &"", func() -> bool: return not on_rail.call())
	run.add(Parts.STRAIGHT, &"", on_rail)
	while not run.is_done() and run.seconds < LIMIT:
		await get_tree().physics_frame
		run.step(1.0 / 60.0)
	var feet: Vector3 = _play.walker.global_position
	_say("%s side of the old street, up the pipes on skates" % ("east" if side > 0.0 else "west"), run.is_done() and feet.y > climb[-1].y - 0.4, run.seconds)  # east side of the old street, up the pipes on skates
	_play.traversal.press(&"skates")


## Lands on a roof, runs off it, opens the wingsuit, and comes down on its feet.
func _drop() -> void:
	var walker := _play.walker
	var roof := _solid_under(ROOF + Vector3.UP * 400.0)
	walker.global_position = Vector3(ROOF.x, roof + 3.0, ROOF.z)
	walker.velocity = Vector3.ZERO
	var seconds := 0.0
	while seconds < LIMIT and not walker.grounded:
		seconds += await _step(Vector3.ZERO)
	_say("onto a roof", absf(walker.global_position.y - roof) < 0.05, seconds)
	seconds = 0.0
	while seconds < LIMIT and walker.grounded:
		seconds += await _step(Vector3.RIGHT, true)
	for i in 30:
		seconds += await _step(Vector3.RIGHT)
	_play.traversal.press(&"wingsuit")
	var is_open: bool = _play.traversal.current != null and _play.traversal.current.id == &"wingsuit"
	var from: Vector3 = walker.global_position
	while seconds < LIMIT and (not walker.grounded or _play.traversal.current != null):
		seconds += await _step(Vector3.ZERO)
	var feet: Vector3 = walker.global_position
	var under := _solid_under(feet + Vector3.UP * 1.5)
	print("  flew %.0f m, down from %.0f m" % [Vector2(feet.x - from.x, feet.z - from.z).length(), roof])  #   flew 84 m, down from 131 m
	_say("off a roof with the wingsuit, down on something solid", is_open and walker.grounded and absf(feet.y - under) < 0.1, seconds)


## One physics step of the character. How long it took.
func _step(way: Vector3, running := false) -> float:
	await get_tree().physics_frame
	_play.walker.walk(way, running, 1.0 / 60.0)
	return 1.0 / 60.0


## The height of the first solid thing under a place.
func _solid_under(place: Vector3) -> float:
	var hit := _place.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(place, place + Vector3.DOWN * 450.0, 1, [_play.walker.get_rid()]))
	return hit.position.y if not hit.is_empty() else -INF


## Says how one of them went.
func _say(what: String, ok: bool, seconds: float) -> void:
	_failed += 0 if ok else 1
	print("%s: %s, %.0f s, ends at %s" % ["ok" if ok else "FAILED", what, seconds, _play.walker.global_position.snappedf(0.1)])  # ok: onto a roof, 1 s, ends at (-24.0, 131.1, -35.0)
