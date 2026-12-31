extends "res://addons/edub_toolkit/sh/record_scenario.gd"
## Films the stores of the Decks: into the clinic and past its shelves, a Loft goes in; the same at the gear shop with a
## Wingpack; then something from either bodega. `film.sh` runs it; `part=9` after its `--` films only from there on.

const SETTLE := 24  ## frames before the first one that is kept: the mirrors and the haze build up over a few
const Y := DecksPlan.DECK + DecksPlan.CURB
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
		_put(Vector3(-17.6, Y, DeckStores.CLINIC_Z), PI / 2.0)
	_waited += 1
	return _waited > SETTLE


## The scenes, part by part.
func begin() -> void:
	var none := Vector2.ZERO
	var fit := func(id: StringName) -> Callable: return func() -> void: (_play.store.screen._rows[id] as Button).pressed.emit()
	_now = int(KeyValueArgs.number(KeyValueArgs.parse(), &"part", 0))
	_parts = [
		[Callable(), Vector2(-1, 0), Vector2(90, -6), 2.3],
		[Callable(), Vector2(-0.3, 0), Vector2(158, -10), 1.3],
		[Callable(), none, Vector2(28, -10), 1.6],
		[_play.store.open, none, Vector2(28, -10), 0.8],
		[fit.call(&"loft"), none, Vector2(28, -10), 1.0],
		[_play.store.close, none, Vector2(75, -8), 0.8],
		# The gear shop.
		[func() -> void: _put(Vector3(17.6, Y, DeckStores.GEAR_Z), -PI / 2.0), Vector2(1, 0), Vector2(-90, -6), 2.3],
		[Callable(), Vector2(0.3, 0), Vector2(-22, -10), 1.3],
		[Callable(), none, Vector2(-152, -10), 1.6],
		[_play.store.open, none, Vector2(-152, -10), 0.8],
		[fit.call(&"wingpack"), none, Vector2(-152, -10), 1.0],
		[_play.store.close, none, Vector2(-100, -8), 0.8],
		# The bodegas, on what is left of the walk around the opening.
		[func() -> void: _put(Vector3(1.2, Y, -15.8), 0.0), Vector2(0, -1), Vector2(-12, -10), 0.9],
		[_play.store.open, none, Vector2(-20, -10), 1.5],
		[func() -> void: _put(Vector3(1.2, Y, 35.8), PI), Vector2(-0.3, 1), Vector2(192, -10), 0.9],
		[_play.store.open, none, Vector2(166, -10), 1.6],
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
