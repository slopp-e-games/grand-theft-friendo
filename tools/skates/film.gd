extends "res://addons/edub_toolkit/sh/record_scenario.gd"
## Films a run on street skates through the Decks: along the opening's rail, down the spiral on its wall and into the
## covered old street. `film.sh` runs it.

const Parts := preload("res://tools/skates/parts.gd")
const ON := SkateMotion.On
const STRAIGHT := Vector3.INF
const SETTLE := 24  ## frames before the first one that is kept: the mirrors and the haze build up over a few
const START := Vector3(2.0, 14.25, 60.0)

var _play: CityPlay
var _run: Parts
var _waited := 0
var _after := 0.0
var _wall_at := INF  ## when it got on the wall


## The block.
func scene() -> String:
	return "res://scenes/decks.tscn"


## It stands, the skates are on, and it has been drawn for a moment.
func is_ready(root: Node) -> bool:
	if _play == null:
		_play = root.get_node(^"Play")
	if not _play.is_physics_processing():
		return false
	if _waited == 0:
		for layer: CanvasLayer in root.find_children("*", "CanvasLayer", true, false):
			layer.hide()
		var view := root.get_viewport()
		view.msaa_3d = Viewport.MSAA_2X
		view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
		_play.walker.stand_at(START, 0.5)
		_play.walker.face(Vector3.FORWARD)
	_waited += 1
	if _waited == 6:
		_play.traversal.press(&"skates")
	return _waited > SETTLE


## The run, part by part.
func begin() -> void:
	_run = Parts.new(_play.walker, _play.traversal, _play.spray)
	var on := _run.is_on
	var at := _run.at
	# Onto the opening's long rail, over the old street, and twice up off it.
	_run.add(Vector3(4.6, 0, 40), &"", func() -> bool: return at.call().z < 41.0)
	_run.add(Vector3(6.5, 0, 30), &"jump", func() -> bool: return on.call(ON.RAIL))
	_run.add(STRAIGHT, &"", func() -> bool: return at.call().z < 26.0)
	_run.add(STRAIGHT, &"jump", func() -> bool: return on.call(ON.AIR))
	_run.add(STRAIGHT, &"trick", func() -> bool: return on.call(ON.RAIL), Vector2(1, 0))
	_run.add(STRAIGHT, &"", func() -> bool: return at.call().z < 5.0)
	_run.add(STRAIGHT, &"jump", func() -> bool: return on.call(ON.AIR))
	_run.add(STRAIGHT, &"trick", func() -> bool: return on.call(ON.RAIL))
	_run.add(STRAIGHT, &"", func() -> bool: return at.call().z < -12.5)
	_run.add(Vector3(-4, 0, -28), &"jump", func() -> bool: return on.call(ON.AIR))
	_run.add(Vector3(-2, 0, -30), &"trick", func() -> bool: return on.call(ON.STREET), Vector2(0, 1))
	# Past the stalls to the spiral, and down on its inner wall.
	_run.add(Vector3(3.6, 0, -40), &"", func() -> bool: return at.call().z < -34.0)
	_run.add(Vector3(3.6, 0, -60), &"", func() -> bool: return at.call().z < -58.0)
	_run.add(Vector3(5, 0, -80), &"boost", func() -> bool: return at.call().z < -77.0)
	_run.add(Vector3(-2, 0, -90.2), &"", func() -> bool: return at.call().z < -84.5)
	_run.add(Vector3(-3, 0, -91), &"jump", func() -> bool: return on.call(ON.RAIL))
	_run.add(STRAIGHT, &"", func() -> bool: return at.call().y < 1.05 or not on.call(ON.RAIL))
	# The covered street: along the wall at its corner, with a tag, and out under the opening.
	_run.add(Vector3(-8.2, 0, -60), &"trick", func() -> bool: return at.call().z > -67.5)
	_run.add(Vector3(-10.4, 0, -57), &"jump", func() -> bool: return on.call(ON.WALL))
	_run.add(STRAIGHT, &"spray", func() -> bool: return _run.seconds > _wall_at + 0.4)
	_run.add(Vector3(-7.8, 0, -44), &"jump", func() -> bool: return on.call(ON.AIR))
	_run.add(Vector3(-7.8, 0, -40), &"trick", func() -> bool: return at.call().z > -47.0, Vector2(-1, 0))
	_run.add(Vector3(0, 0, -41), &"", func() -> bool: return at.call().x > -3.5)
	_run.add(Vector3(0, 0, 40), &"boost", func() -> bool: return at.call().z > 12.0)


## One tick of it.
func step(delta: float) -> void:
	_run.step(delta)
	if _wall_at == INF and _run.is_on(ON.WALL):
		_wall_at = _run.seconds
	if _run.is_done():
		_after += delta


## A second after the last part.
func is_done() -> bool:
	return _after > 1.0 or _run.seconds > 45.0
