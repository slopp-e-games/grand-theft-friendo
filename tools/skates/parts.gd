extends RefCounted
## A run on skates written down: where to steer, what to press and when to go on to the next part. Goes through the
## same steps a player's keys go through. `step` stands in for the walker's own reading of the keys.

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

var walker: ThirdPersonWalker
var traversal: Traversal
var spray: Callable
var parts: Array[Stretch] = []
var now := 0
var seconds := 0.0

var _began := false
var _was := -1


## For this character, who tags by calling `p_spray`.
func _init(p_walker: ThirdPersonWalker, p_traversal: Traversal, p_spray: Callable) -> void:
	walker = p_walker
	traversal = p_traversal
	spray = p_spray


## Adds a part to the end.
func add(toward: Vector3, press: StringName, over: Callable, stick := Vector2.ZERO) -> void:
	parts.append(Stretch.new(toward, press, over, stick))


## The skates.
func skates() -> StreetSkates:
	return traversal.moves()[0] as StreetSkates


## Where the feet are.
func at() -> Vector3:
	return walker.global_position


## Whether it is on that.
func is_on(on: ON) -> bool:
	return skates().motion.on == on


## Whether all of it is done.
func is_done() -> bool:
	return now >= parts.size()


## One step of the run. After the last part it rolls straight on.
func step(delta: float) -> void:
	walker.set_physics_process(false)
	seconds += delta
	var part: Stretch = null if is_done() else parts[now]
	var wish := Vector3.ZERO
	if part != null and part.toward != STRAIGHT:
		wish = ((part.toward - at()) * Vector3(1, 0, 1)).normalized()
	walker.vaulting = false
	var boosts := false
	if part != null and not _began:
		_began = true
		match part.press:
			&"jump":
				walker.vaulting = true
			&"boost":
				boosts = true
			&"spray":
				spray.call()
			&"trick":
				traversal.wish.stick = part.stick
				traversal.press(&"skate_trick")
	walker.walk(wish, boosts, delta)
	_tell()
	if part != null and part.over.call():
		now += 1
		_began = false


## A line for each time it gets on something else.
func _tell() -> void:
	var motion := skates().motion
	if motion.on != _was:
		_was = motion.on
		print("%5.1f s  %-6s  %4.1f m/s  %d links  %d cans  part %d  %s" % [seconds, ON.keys()[motion.on], motion.speed, motion.run.links, motion.run.cans, now, at().snappedf(0.1)])  #   9.5 s  RAIL    12.8 m/s  5 links  2 cans  part 11  (28.0, 2.1, -44.0)
