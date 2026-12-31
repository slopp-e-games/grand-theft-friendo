class_name PaintEyes
extends TraversalMove
## Looking out of the tags on the walls, anybody's, as if each were an eye. The player's own camera goes there, so it
## is never drawn twice; the body stands where it was, for everybody to see, and its player can't see it.
## Owns: which tags are near enough, going from one to the next, and how far one can look around from a wall.

const REACH := 90.0  ## metres from the body to a tag
const OUT := 1.2  ## metres off the wall: paint on a shop front lies behind its counter
const CLEAR := 0.15  ## and this much short of what is in the way
const FIELD := 95.0  ## degrees; wider than the walking view, because it can't lean out
const ASIDE_MOST := deg_to_rad(82.0)
const UP_MOST := deg_to_rad(70.0)
const PUSH := 0.6  ## of the stick, that goes to another tag
const REST := 0.3  ## and back to here before the next
const FALLS_S := 0.3  ## without ground under the feet

## Set by `CityPlay`.
var paint: SprayPaint

var _eye: Camera3D  ## only while it looks
var _tags: Array = []  ## [key, place, the way the wall faces, colour], the nearest first
var _at := 0
var _is_pushed := false
var _from := Vector2.ZERO  ## the view's turn and height when it got to this tag
var _was_looking := Vector3.FORWARD


## Its name, number and keys.
func _init() -> void:
	id = &"paint_eyes"
	number = 15
	shown = "Paint Eyes: look out of a tag"
	keys = [InputMappingBuilder.key(KEY_G), InputMappingBuilder.pad_button(JOY_BUTTON_LEFT_SHOULDER)]
	poses_file = "res://scripts/play/eyes/paint_eyes_pose.json"
	uses_up = true


## Looks, and stops looking. It takes a body that stands, and a tag.
func pressed() -> void:
	if traversal.current == self:
		_stop()
		return
	if not walker.grounded or traversal.current != null or paint == null or is_instance_valid(walker.hand.held) or is_instance_valid(walker.equipment.equipped):
		return
	_tags = near(paint.stamps(), walker.global_position)
	if _tags.is_empty():
		EventBus.emit(PaintEyesLooked.new(PaintEyesLooked.NOTHING_NEAR, 0))
		return
	traversal.start(id)


## The tags within reach of a place, the nearest first. `stamps` as `SprayPaint.stamps` gives them.
static func near(stamps: Dictionary[int, Array], place: Vector3) -> Array:
	var out: Array = []
	for key in stamps:
		if (stamps[key][0] as Vector3).distance_to(place) <= REACH:
			out.append([key] + stamps[key])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[1].distance_squared_to(place) < b[1].distance_squared_to(place))
	return out


## Out of the nearest one.
func begin() -> void:
	walker.grounded = true
	_was_looking = walker.view_direction()
	_is_pushed = true
	_eye = Camera3D.new()
	_eye.fov = FIELD
	_eye.near = 0.05
	paint.add_child(_eye)
	_look_out_of(0)
	_eye.make_current()


## The body stands; the stick goes from tag to tag, the view looks around.
func step(delta: float) -> void:
	walker.ride_on(Vector3.ZERO, delta)
	if wish().up or traversal.air_s > FALLS_S:
		_stop()
		return
	var push := wish().stick.x
	if absf(push) > PUSH and not _is_pushed:
		_is_pushed = true
		_go_on(signi(roundi(push)))
	elif absf(push) < REST:
		_is_pushed = false
	_aim()


## The view goes back behind the body, which looks where it looked before.
func end() -> void:
	_eye.queue_free()
	walker.face(_was_looking)
	walker.camera.make_current()
	EventBus.emit(PaintEyesLooked.new(PaintEyesLooked.STOPPED, 0))


## Two fingers at the temple.
func show(look: TraversalLook, _now: TraversalState, _delta: float) -> void:
	look.act(&"paint_eyes")


## The view doesn't open up for it.
func rush() -> float:
	return 0.0


## The tag it looks out of now: [key, place, the way the wall faces, colour].
func tag() -> Array:
	return _tags[_at]


## Back to the feet.
func _stop() -> void:
	traversal.stop()
	walker.grounded = true


## The next tag to that side that is still on its wall.
func _go_on(by: int) -> void:
	for k in _tags.size() - 1:
		var next := posmod(_at + by * (k + 1), _tags.size())
		if paint.has(_tags[next][0]):
			_look_out_of(next)
			return


## Puts the eye into a tag, looking straight out.
func _look_out_of(which: int) -> void:
	_at = which
	var normal: Vector3 = tag()[2]
	_eye.global_position = tag()[1] + normal * _room_before(tag()[1], normal)
	_from = Vector2(walker.view_yaw(), asin(walker.view_direction().y))
	_aim()
	EventBus.emit(PaintEyesLooked.new(which + 1, _tags.size(), walker.global_position.distance_to(tag()[1]), SprayPaint.COLOURS[tag()[3]]))


## How far out the eye can go.
func _room_before(place: Vector3, normal: Vector3) -> float:
	var ray := PhysicsRayQueryParameters3D.create(place + normal * 0.03, place + normal * (OUT + CLEAR), 1, [walker.get_rid()])
	var hit := walker.get_world_3d().direct_space_state.intersect_ray(ray)
	return OUT if hit.is_empty() else maxf(place.distance_to(hit.position) - CLEAR, 0.05)


## Turns the eye by as much as the view was turned since, never into the wall.
func _aim() -> void:
	var normal: Vector3 = tag()[2]
	var aside := clampf(angle_difference(_from.x, walker.view_yaw()), -ASIDE_MOST, ASIDE_MOST)
	var up := clampf(asin(walker.view_direction().y) - _from.y, -UP_MOST, UP_MOST)
	_eye.global_basis = Basis.from_euler(Vector3(up, atan2(-normal.x, -normal.z) + aside, 0.0))
