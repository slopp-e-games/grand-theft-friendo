extends "res://addons/edub_toolkit/sh/record_scenario.gd"
## Films the clinic and the gear shop: the Loft and Paint Eyes go in and the Loft is flown, the Wingpack takes its place
## and is flown, then a look out of two tags. `film.sh` runs it; `part=19` after its `--` films only from there on.

const SETTLE := 24  ## frames before the first one that is kept: the mirrors and the haze build up over a few
const Y := DecksPlan.DECK + DecksPlan.CURB
const PAINTED: Array[Vector3] = [Vector3(-19.7, Y, 20.0), Vector3(19.7, Y, 46.0)]  ## where the two tags are sprayed from
const TURN := 2.4  ## radians a second at most

var _play: CityPlay
var _waited := 0
var _seconds := 0.0
var _part_began := 0.0
var _now := 0
var _began := -1
var _look := Vector2(0.0, -0.2)  ## yaw and pitch that the view turns to
## [what to do as it begins; where to go, as x and z; where to look, yaw and pitch in degrees; seconds]
var _parts: Array[Array] = []


## The block.
func scene() -> String:
	return "res://scenes/decks.tscn"


## It stands, two walls are painted, and it has been drawn for a moment.
func is_ready(root: Node) -> bool:
	if _play == null:
		_play = root.get_node(^"Play")
	if not _play.is_physics_processing():
		return false
	if _waited == 0:
		root.get_viewport().msaa_3d = Viewport.MSAA_2X
		_play.walker.set_physics_process(false)
	# A wall is only met once the character has stood before it for a moment.
	for k in PAINTED.size():
		if _waited == k * 4:
			_put(PAINTED[k], PI * (0.5 - k))
		elif _waited == k * 4 + 3:
			_play.walker.walk(Vector3.ZERO, false, 1.0 / 60.0)
			print("painted: ", _play.spray())
	if _waited == PAINTED.size() * 4:
		_put(Vector3(0.6, Y, -15.7), 0.0)
	_waited += 1
	return _waited > SETTLE


## The scenes, part by part.
func begin() -> void:
	var north := Vector2(0, -1)
	var south := Vector2(0, 1)
	var none := Vector2.ZERO
	var press := func(id: StringName) -> Callable: return func() -> void: _play.traversal.press(id)
	var fit := func(id: StringName) -> Callable: return func() -> void: (_play.store.screen._rows[id] as Button).pressed.emit()
	var focus := func(id: StringName) -> Callable: return func() -> void: (_play.store.screen._rows[id] as Button).grab_focus()
	_now = int(KeyValueArgs.number(KeyValueArgs.parse(), &"part", 0))
	_parts = [
		[Callable(), north, Vector2(0, -12), 1.7],
		[Callable(), none, Vector2(-20, -10), 0.5],
		[_play.store.open, none, Vector2(-20, -10), 1.0],
		[fit.call(&"loft"), none, Vector2(-20, -10), 1.0],
		[focus.call(&"paint_eyes"), none, Vector2(-20, -10), 0.5],
		[fit.call(&"paint_eyes"), none, Vector2(-20, -10), 1.2],
		[_play.store.close, none, Vector2(180, -8), 1.3],
		[Callable(), south, Vector2(180, -8), 1.3],
		[press.call(&"flight"), Vector2(0, 0.6), Vector2(180, 24), 3.0],
		[Callable(), south, Vector2(180, -12), 2.4],
		# The gear shop.
		[func() -> void: _put(Vector3(0.6, Y, 36.0), PI), south, Vector2(180, -12), 1.1],
		[_play.store.open, none, Vector2(180, -12), 1.0],
		[fit.call(&"wingpack"), none, Vector2(180, -12), 1.5],
		[_play.store.close, none, Vector2(20, -8), 1.4],
		[Callable(), north, Vector2(0, -8), 0.55],
		[func() -> void: _hold(true), north, Vector2(0, 2), 0.25],
		[press.call(&"jetpack"), Vector2(0, -0.4), Vector2(0, 8), 2.6],
		[func() -> void:
			_hold(false)
			_play.traversal.release(&"jetpack")
			_play.traversal.press(&"wingsuit"), none, Vector2(0, -28), 2.2],
		[Callable(), none, Vector2(28, -6), 1.2],
		# Out of the paint.
		[func() -> void: _put(Vector3(-7.8, Y, 30.0), PI), none, Vector2(180, -8), 0.9],
		[press.call(&"paint_eyes"), none, Vector2(180, -8), 0.8],
		[Callable(), none, Vector2(125, -8), 1.4],
		[Callable(), Vector2(-99, 0), Vector2(125, -8), 0.15],
		[Callable(), none, Vector2(96, -8), 1.8],
		[press.call(&"paint_eyes"), none, Vector2(180, -8), 1.0],
	]


## One tick of it.
func step(delta: float) -> void:
	_seconds += delta
	var walker := _play.walker
	if _now < _parts.size() and _seconds - _part_began >= _parts[_now][3]:
		_now += 1
		_part_began = _seconds
	if _now >= _parts.size():
		return
	var part := _parts[_now]
	if _began != _now:
		_began = _now
		if (part[0] as Callable).is_valid():
			part[0].call()
	if _play.store.screen != null:
		return
	_look = Vector2(deg_to_rad(part[2].x), deg_to_rad(part[2].y))
	var off := Vector2(angle_difference(walker.view_yaw(), _look.x), _look.y - asin(walker.view_direction().y))
	var turn := (off * 6.0).limit_length(TURN) * delta
	walker.turn_view(Vector2(-turn.x, -turn.y))
	var way := Vector3(part[1].x, 0.0, part[1].y)
	if way.x < -90.0:
		way = Basis(Vector3.UP, walker.view_yaw()) * Vector3.RIGHT  # the stick to the right
	walker.walk(way, false, delta)


## A moment after the last part.
func is_done() -> bool:
	return _now >= _parts.size()


## Stands somewhere else, for the next scene.
func _put(place: Vector3, yaw: float) -> void:
	_play.traversal.stop()
	_play.walker.velocity = Vector3.ZERO
	_play.walker.stand_at(place, 0.5)
	_play.walker.face(Vector3.FORWARD.rotated(Vector3.UP, yaw))
	_play.walker.orbit.snap_to_target()


## Jump, held.
func _hold(on: bool) -> void:
	_play.walker.vaulting = on
	if on:
		_play.walker.jump()
