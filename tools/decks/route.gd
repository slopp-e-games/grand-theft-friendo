extends RefCounted
## Walks the game's character along a list of places by the same calls that the keys end in, and turns the view the
## way a hand on a mouse does. For the Decks' walking test and film.

const NEAR_ENOUGH := 0.35
const TURN_SPEED := 1.9  ## radians a second at most

var walker: ThirdPersonWalker
var running := false
var turned_by_hand := false  ## somebody else sets `view`
var view := Vector2.ZERO  ## yaw and pitch to turn to

var _places: Array[Vector3] = []
var _pitch := 0.0
var _speed := Vector2.ZERO


## Takes `character` over from the keys.
func _init(character: ThirdPersonWalker) -> void:
	walker = character
	walker.set_physics_process(false)
	view = Vector2(walker.orbit.yaw, -walker.orbit.pitch)
	_pitch = view.y


## Goes on to these places after the ones before. Only X and Z count: the ground decides the height.
func go(places: Array[Vector3]) -> void:
	_places.append_array(places)


## How far up or down to look while walking, in degrees.
func look(degrees: float) -> void:
	_pitch = deg_to_rad(degrees)


## Whether every place has been reached.
func is_there() -> bool:
	return _places.is_empty()


## One physics step.
func step(delta: float) -> void:
	var way := Vector3.ZERO
	if not _places.is_empty():
		way = (_places[0] - walker.global_position) * Vector3(1, 0, 1)
		if way.length() < NEAR_ENOUGH:
			_places.pop_front()
	if way.length() > 0.6 and not turned_by_hand:
		view = Vector2(atan2(-way.x, -way.z), _pitch)
	_turn(delta)
	walker.crouch(false, delta)
	walker.walk(way.normalized(), running, delta)


## Turns the view, easing in and out.
func _turn(delta: float) -> void:
	var off := Vector2(angle_difference(walker.orbit.yaw, view.x), view.y + walker.orbit.pitch)
	_speed = _speed.move_toward((off * 3.0).limit_length(TURN_SPEED), 5.0 * delta)
	walker._turn(-_speed * delta)
