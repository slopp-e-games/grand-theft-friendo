extends "res://addons/edub_toolkit/sh/record_scenario.gd"
## Films a run on the hoverboard through the Decks: carving over the deck, down through the opening with a slam, and up
## the walls of the old street. `film.sh` runs it. After `--`, `trace=true` writes the run down.

const ON := BoardMotion.On
const NOTHING := Vector3.INF
const SETTLE := 24  ## frames before the first one that is kept: the mirrors and the haze build up over a few
const START := Vector3(-3.0, 14.25, 66.0)

var _play: CityPlay
var _board: HoverBoard
var _waited := 0
var _seconds := 0.0
var _now := 0
var _began := -1
var _was := -1
var _trace: bool = KeyValueArgs.parse().has(&"trace")
## [where to steer, or NOTHING for `stick`; stick; is the pop held; what to press as it begins; when it is over]
var _parts: Array[Array] = []


## The block.
func scene() -> String:
	return "res://scenes/decks.tscn"


## It stands, the board is out, and it has been drawn for a moment.
func is_ready(root: Node) -> bool:
	if _play == null:
		_play = root.get_node(^"Play")
	if not _play.is_physics_processing():
		return false
	if _waited == 0:
		for layer: CanvasLayer in root.find_children("*", "CanvasLayer", true, false):
			layer.hide()
		root.get_viewport().msaa_3d = Viewport.MSAA_2X
		_play.walker.stand_at(START, 0.5)
		_play.walker.face(Vector3.FORWARD)
	_waited += 1
	if _waited == 6:
		_play.traversal.press(&"board")
		_board = _play.traversal.current as HoverBoard
		_play.walker.set_physics_process(false)
	return _waited > SETTLE


## The run, part by part.
func begin() -> void:
	var at := func() -> Vector3: return _play.walker.global_position
	var on := func(what: ON) -> bool: return _board.motion.on == what
	_parts = [
		# Carving over the deck, and over the rail into the opening.
		[Vector3(3.2, 0, 52), Vector2(0, 1), false, &"", func() -> bool: return at.call().z < 54.0],
		[Vector3(0.5, 0, 36), Vector2(0, 1), true, &"", func() -> bool: return at.call().z < 38.0],
		[NOTHING, Vector2(0, 0), false, &"", func() -> bool: return at.call().z < 31.0],
		[NOTHING, Vector2(0, 0), false, &"slam", func() -> bool: return on.call(ON.STREET)],
		# Down the old street on paint, straight at a column, and up it back to the deck.
		[Vector3(-6.0, 0, 0), Vector2(0, 1), false, &"burn", func() -> bool: return on.call(ON.WALL)],
		[NOTHING, Vector2(0.12, 1), false, &"", func() -> bool: return not on.call(ON.WALL)],
		[NOTHING, Vector2(-1, 0), false, &"", func() -> bool: return _seconds > _part_began + 1.5],
		[NOTHING, Vector2(0, 0), false, &"", func() -> bool: return on.call(ON.STREET)],
		# Over the road and up a tower, a tag on the way, and down again.
		[Vector3(-30, 0, -16), Vector2(0, 1), false, &"", func() -> bool: return on.call(ON.WALL)],
		[NOTHING, Vector2(0.3, 1), false, &"spray", func() -> bool: return _board.motion.flow.y < 0.0],
		[NOTHING, Vector2(0.4, -1), false, &"", func() -> bool: return not on.call(ON.WALL)],
		# One big pop with a spin, and sideways to a stop.
		[Vector3(-7, 0, -66), Vector2(0, 1), true, &"", func() -> bool: return _seconds > _part_began + 1.0],
		[NOTHING, Vector2(1, 0), false, &"", func() -> bool: return _seconds > _part_began + 0.8],
		[NOTHING, Vector2(0, 0), false, &"", func() -> bool: return on.call(ON.STREET) and _seconds > _part_began + 0.1],
		[NOTHING, Vector2(1, -1), false, &"", func() -> bool: return _board.motion.speed() < 0.5],
	]


var _part_began := 0.0


## One tick of it.
func step(delta: float) -> void:
	_seconds += delta
	var walker := _play.walker
	var part: Array = _parts[_now] if _now < _parts.size() else [NOTHING, Vector2.ZERO, false, &"", func() -> bool: return false]
	var stick: Vector2 = part[1]
	var motion := _board.motion
	if part[0] != NOTHING:
		var way: Vector3 = (part[0] - walker.global_position) * Vector3(1, 0, 1)
		# The nose goes ahead of where the board slides, by as much as it still has to come round.
		var goes := motion.heading()
		var ahead := goes.signed_angle_to(way.normalized(), Vector3.UP) * 1.5 - goes.signed_angle_to(motion.nose, Vector3.UP)
		stick.x = clampf(-ahead * 2.0, -1.0, 1.0)
	walker.vaulting = part[2]
	if _began != _now:
		_began = _now
		_part_began = _seconds
		if part[3] == &"slam":
			_play.traversal.press(&"skate_trick")
		elif part[3] == &"spray":
			_play.spray()
	walker.walk(Basis(Vector3.UP, walker.view_yaw()) * Vector3(stick.x, 0, -stick.y), part[3] == &"burn", delta)
	if _trace and (motion.on != _was or fmod(_seconds, 1.0) < delta):
		_was = motion.on
		print("%5.2f  %-6s  part %2d  %4.1f m/s  %s  flow %s%s" % [_seconds, ON.keys()[motion.on], _now, motion.speed(), walker.global_position.snappedf(0.1), motion.flow.snappedf(0.1), "  wobbles" if motion.wobbling > 0.0 else ""])  #  4.25  AIR     part  2  11.2 m/s  (-1.4, 16.0, 35.1)  flow (0.3, 2.1, -11.0)
	if part[4].call():
		_now += 1


## A moment after the last part.
func is_done() -> bool:
	return _now >= _parts.size() and _seconds > _part_began + 1.5 or _seconds > 40.0
