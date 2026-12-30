extends Node
## Skates one loop of the `SkateYard` by script and says what happened, to see that the loop can be done. After `--`:
## `shots=DIR` saves a picture twice a second.

const Parts := preload("res://tools/skates/parts.gd")
const ON := SkateMotion.On
const STRAIGHT := Vector3.INF

@onready var _yard: SkateYardPlay = $Yard

var _run: Parts
var _shots := ""
var _shot := 0


## Writes the run down.
func _ready() -> void:
	process_physics_priority = -1
	_shots = KeyValueArgs.parse().get(&"shots", "")
	_run = Parts.new(_yard.walker, _yard.traversal, _yard.spray)
	var on := _run.is_on
	var at := _run.at
	_run.add(Vector3(0, 0, 4), &"", func() -> bool: return on.call(ON.AIR))
	_run.add(Vector3(0, 0, -18), &"", func() -> bool: return on.call(ON.RAIL))
	_run.add(STRAIGHT, &"", func() -> bool: return at.call().z < -16.6)
	_run.add(Vector3(0, 0, -40), &"jump", func() -> bool: return on.call(ON.AIR))
	_run.add(Vector3(0, 0, -40), &"trick", func() -> bool: return on.call(ON.RAIL), Vector2(1, 0))
	_run.add(STRAIGHT, &"", func() -> bool: return at.call().x > 25.5)
	_run.add(Vector3(40, 0, -48), &"jump", func() -> bool: return on.call(ON.AIR))
	_run.add(Vector3(40, 0, -60), &"", func() -> bool: return on.call(ON.WALL))
	_run.add(STRAIGHT, &"spray", func() -> bool: return at.call().x > 33.4)
	_run.add(Vector3(50, 0, -41.5), &"jump", func() -> bool: return on.call(ON.AIR))
	_run.add(Vector3(50, 0, -41.5), &"", func() -> bool: return on.call(ON.RAIL))
	_run.add(STRAIGHT, &"", func() -> bool: return at.call().x > 45.8)
	_run.add(Vector3(52, 0, -30), &"jump", func() -> bool: return on.call(ON.AIR))
	_run.add(Vector3(52, 0, -30), &"trick", func() -> bool: return on.call(ON.STREET))
	_run.add(Vector3(49.5, 0, -22), &"", func() -> bool: return at.call().z > -30.0)
	_run.add(Vector3(48, 0, -8), &"jump", func() -> bool: return on.call(ON.RAIL))
	_run.add(STRAIGHT, &"", func() -> bool: return at.call().z > 8.2)
	_run.add(Vector3(47.8, 0, 30), &"jump", func() -> bool: return on.call(ON.AIR))
	_run.add(Vector3(47.5, 0, 30), &"trick", func() -> bool: return on.call(ON.RAIL), Vector2(0, 1))
	_run.add(STRAIGHT, &"boost", func() -> bool: return not on.call(ON.RAIL))
	_run.add(Vector3(-4, 0, 20), &"", func() -> bool: return on.call(ON.STREET))
	_run.add(Vector3(-9.2, 0, 6), &"", func() -> bool: return at.call().z < 6.0)
	_run.add(Vector3(-8.6, 0, -21), &"spray", func() -> bool: return at.call().z < -2.0)
	_run.add(Vector3(-8.6, 0, -21), &"spray", func() -> bool: return at.call().z < -14.0)
	_run.add(Vector3(-8, 0, -30), &"", func() -> bool: return at.call().z < -22.0)


## One step of it.
func _physics_process(delta: float) -> void:
	if not _run.skates().worn:
		return
	_run.step(delta)
	if _run.is_done() or _run.seconds > 40.0:
		print("SkateRun: %d of %d parts in %.1f s" % [_run.now, _run.parts.size(), _run.seconds])  # SkateRun: 25 of 25 parts in 17.3 s
		get_tree().quit(0 if _run.is_done() else 1)
		set_physics_process(false)


## The pictures.
func _process(_delta: float) -> void:
	if _shots != "" and _run.seconds >= _shot * 0.5:
		_shot += 1
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%03d.jpg" % [_shots, _shot])  # /tmp/shots/012.jpg
