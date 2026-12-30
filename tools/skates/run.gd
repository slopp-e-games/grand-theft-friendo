extends Node
## Skates one loop of the `SkateYard` by script, through the same steps a player's keys go through, and says what
## happened. For the film (`film.sh`) and to see that the loop can be done. After `--`: `shots=DIR` saves a picture
## twice a second.

## A stretch of the run: where to steer, what to press as it begins, and when it is over.
class Stretch:
	extends RefCounted
	var toward: Vector3
	var press: StringName
	var stick: Vector2
	var over: Callable

	## Toward a place, or straight on when that is INF.
	func _init(p_toward: Vector3, p_press: StringName, p_over: Callable, p_stick := Vector2.ZERO) -> void:
		toward = p_toward
		press = p_press
		over = p_over
		stick = p_stick

const ON := SkateMotion.On
const STRAIGHT := Vector3.INF

@onready var _yard: SkateYardPlay = $Yard

var _parts: Array[Stretch] = []
var _now := 0
var _began := false
var _seconds := 0.0
var _was := -1
var _shots := ""
var _shot := 0


## Writes the run down.
func _ready() -> void:
	process_physics_priority = -1
	_shots = KeyValueArgs.parse().get(&"shots", "")
	_parts = [
		_part(Vector3(0, 0, 4), &"", func() -> bool: return _is(ON.AIR)),
		_part(Vector3(0, 0, -18), &"", func() -> bool: return _is(ON.RAIL)),
		_part(STRAIGHT, &"", func() -> bool: return _at().z < -8.0),
		_part(STRAIGHT, &"", func() -> bool: return _at().z < -16.6),
		_part(Vector3(0, 0, -40), &"jump", func() -> bool: return _is(ON.AIR)),
		_part(Vector3(0, 0, -40), &"trick", func() -> bool: return _is(ON.RAIL), Vector2(1, 0)),
		_part(STRAIGHT, &"", func() -> bool: return _at().x > 25.5),
		_part(Vector3(40, 0, -48), &"jump", func() -> bool: return _is(ON.AIR)),
		_part(Vector3(40, 0, -60), &"", func() -> bool: return _is(ON.WALL)),
		_part(STRAIGHT, &"spray", func() -> bool: return _at().x > 33.4),
		_part(Vector3(50, 0, -41.5), &"jump", func() -> bool: return _is(ON.AIR)),
		_part(Vector3(50, 0, -41.5), &"", func() -> bool: return _is(ON.RAIL)),
		_part(STRAIGHT, &"", func() -> bool: return _at().x > 45.8),
		_part(Vector3(52, 0, -30), &"jump", func() -> bool: return _is(ON.AIR)),
		_part(Vector3(52, 0, -30), &"trick", func() -> bool: return _is(ON.STREET)),
		_part(Vector3(49.5, 0, -22), &"", func() -> bool: return _at().z > -30.0),
		_part(Vector3(48, 0, -8), &"jump", func() -> bool: return _is(ON.RAIL)),
		_part(STRAIGHT, &"", func() -> bool: return _at().z > 8.2),
		_part(Vector3(47.8, 0, 30), &"jump", func() -> bool: return _is(ON.AIR)),
		_part(Vector3(47.5, 0, 30), &"trick", func() -> bool: return _is(ON.RAIL), Vector2(0, 1)),
		_part(STRAIGHT, &"boost", func() -> bool: return not _is(ON.RAIL)),
		_part(Vector3(-4, 0, 20), &"", func() -> bool: return _is(ON.STREET)),
		_part(Vector3(-9.2, 0, 6), &"", func() -> bool: return _at().z < 6.0),
		_part(Vector3(-8.6, 0, -21), &"spray", func() -> bool: return _at().z < -2.0),
		_part(Vector3(-8.6, 0, -21), &"spray", func() -> bool: return _at().z < -14.0),
		_part(Vector3(-8, 0, -30), &"", func() -> bool: return _at().z < -22.0),
		_part(Vector3(-8, 0, 30), &"", func() -> bool: return _skates().motion.speed < 0.5),
	]


## A part of the run.
func _part(toward: Vector3, press: StringName, over: Callable, stick := Vector2.ZERO) -> Stretch:
	return Stretch.new(toward, press, over, stick)


## The skates.
func _skates() -> StreetSkates:
	return _yard.traversal.moves()[0] as StreetSkates


## Where the feet are.
func _at() -> Vector3:
	return _yard.walker.global_position


## Whether it is on that.
func _is(on: ON) -> bool:
	return _skates().motion.on == on


## One step of the run, in place of the walker's own reading of the keys.
func _physics_process(delta: float) -> void:
	if not _skates().worn:
		return
	var walker := _yard.walker
	walker.set_physics_process(false)
	_seconds += delta
	if _now >= _parts.size() or _seconds > 40.0:
		print("SkateRun: %d of %d parts in %.1f s" % [_now, _parts.size(), _seconds])  # SkateRun: 27 of 27 parts in 24.3 s
		get_tree().quit(0 if _now >= _parts.size() else 1)
		set_physics_process(false)
		return
	var part := _parts[_now]
	var wish := Vector3.ZERO
	if part.toward != STRAIGHT:
		wish = ((part.toward - _at()) * Vector3(1, 0, 1)).normalized()
	walker.vaulting = false
	var boosts := false
	if not _began:
		_began = true
		match part.press:
			&"jump":
				walker.vaulting = true
			&"boost":
				boosts = true
			&"spray":
				_yard.spray()
			&"trick":
				_yard.traversal.wish.stick = part.stick
				_yard.traversal.press(&"skate_trick")
	walker.walk(wish, boosts, delta)
	_tell()
	if part.over.call():
		_now += 1
		_began = false


## A line for each time it gets on something else.
func _tell() -> void:
	var motion := _skates().motion
	if motion.on != _was:
		_was = motion.on
		print("%5.1f s  %-6s  %4.1f m/s  %d links  %d cans" % [_seconds, ON.keys()[motion.on], motion.speed, motion.run.links, motion.run.cans])  #   9.5 s  RAIL    12.8 m/s  5 links  2 cans


## The pictures.
func _process(_delta: float) -> void:
	if _shots != "" and _seconds >= _shot * 0.5:
		_shot += 1
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%03d.jpg" % [_shots, _shot])  # /tmp/shots/012.jpg
