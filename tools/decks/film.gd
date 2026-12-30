extends "res://addons/edub_toolkit/sh/record_scenario.gd"
## Films the Decks' block, one of three shots (`shot=1` and so on, after `--`): the covered old street and up the
## stairs to the deck by the game's walking character, then the fast road at the height of a driver's eyes.
##
##   GODOT_CMD=godot bash addons/edub_toolkit/sh/record.sh res://tools/decks/film.gd --fps 30 --out recordings/decks1 -- shot=1 online=false look=1
##
## `film.sh` films all three and joins them.

const SETTLE := 24  ## frames before the first one that is kept: the mirrors and the haze build up over a few
const EYES := 1.35  ## metres over the fast road
const LANE := 2.4  ## metres right of the middle: the fast lane
const LENGTHS: Array[float] = [9.5, 12.0, 10.2]  ## seconds, shot by shot
const CLEAR := 13.0  ## metres to the next car, always
const SPEED := 38.0
const STREET_CLOCK := 7.5  ## when nobody of the crowd walks into the picture
const CROSSING := Vector2(5.0, 7.4)  ## seconds into the second shot, over the deck's road
const START := 66.0  ## metres along the fast road

var _place: DecksBlock
var _route: RefCounted
var _shot := 1
var _waited := 0
var _camera: Camera3D
var _road: LaneFlow
var _far := START
var _seconds := 0.0
var _since := 0.0  ## seconds at the rail


## The block.
func scene() -> String:
	return "res://scenes/decks.tscn"


## It stands, and has been drawn for a moment.
func is_ready(root: Node) -> bool:
	if _place == null:
		_place = root
		_shot = int(KeyValueArgs.number(KeyValueArgs.parse(), &"shot", 1))
	if not _place.get_node(^"Play").is_physics_processing():
		return false
	if _waited == 0:
		_set_up()
	_waited += 1
	return _waited > SETTLE


## The words on the screen away, and everybody at their marks.
func _set_up() -> void:
	for layer: CanvasLayer in _place.find_children("*", "CanvasLayer", true, false):
		layer.hide()
	var walker: ThirdPersonWalker = (_place.get_node(^"Play") as CityPlay).walker
	var view := _place.get_viewport()
	view.msaa_3d = Viewport.MSAA_2X
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	match _shot:
		1:
			walker.stand_at(Vector3(-3.7, 0.1, 50.0), 0.5)
			walker.face(Vector3(0.06, 0.02, -1).normalized())
		2:
			walker.stand_at(Vector3(-27.4, 9.2, 3.1), 0.6)
			walker.face(Vector3(1, 0.1, 0).normalized())
		3:
			_camera = Camera3D.new()
			_camera.fov = 72.0
			_camera.far = 1600.0
			_place.add_child(_camera)
			walker.process_mode = Node.PROCESS_MODE_DISABLED
			_camera.make_current()
			_road = _lane()
			_drive(0.0)
			return
	_route = load("res://tools/decks/route.gd").new(walker)


## The character sets off.
func begin() -> void:
	match _shot:
		3:
			_place.set_clock(_free_moment())
		1:
			_place.set_clock(KeyValueArgs.number(KeyValueArgs.parse(), &"clock", STREET_CLOCK))
			_route.look(9.0)
			_route.go([Vector3(-3.7, 0, 26.0)] as Array[Vector3])
		2:
			_place.set_clock(_gap_in_the_road())
			_route.running = true
			_route.look(4.0)
			_route.go([Vector3(-17.6, 0, 3.1), Vector3(-14.0, 0, 3.0), Vector3(-7.75, 0, 1.5)] as Array[Vector3])


## One tick of it.
func step(delta: float) -> void:
	_seconds += delta
	if _shot == 3:
		_drive(delta)
		return
	if _shot == 1:
		# looks up along the signs, over to the other side, and ahead again
		_route.turned_by_hand = true
		var over := smoothstep(1.5, 4.0, _seconds) * (1.0 - smoothstep(5.5, 8.0, _seconds))
		_route.view = Vector2(deg_to_rad(2.0 - 14.0 * over), deg_to_rad(6.0 + 8.0 * over))
	elif _route.is_there():
		# at the rail: down into the old street, then up at the fast road and the Coil
		_route.running = false
		_route.turned_by_hand = true
		_since += delta
		_route.view = Vector2(deg_to_rad(-62.0), deg_to_rad(-27.0)) if _since < 3.0 else Vector2(deg_to_rad(-7.0), deg_to_rad(7.0))
	_route.step(delta)


## Whether the shot is over.
func is_done() -> bool:
	return _seconds > LENGTHS[_shot - 1]


## Moves the camera along the lane, looking a little into the bend.
func _drive(delta: float) -> void:
	_far += SPEED * delta
	var here := _road.at(_far)
	var ahead := _road.at(_far + 26.0)
	_camera.look_at_from_position(here.origin + Vector3.UP * EYES, ahead.origin + Vector3.UP * (EYES + 1.1))


## The traffic's own lane.
func _lane() -> LaneFlow:
	var from := DeckRoad.beside(DecksPlan.fast_line(), LANE)[0]
	for lane in _place.traffic.lanes:
		if lane.line[0].distance_to(from) < 0.5:
			return lane
	return null


## A moment of the clock with the longest gap between cars where the character crosses the deck's road.
func _gap_in_the_road() -> float:
	var over := Vector3(-14.3, DecksPlan.DECK, 2.6)
	var best := Vector2.ZERO  # the moment, how near the nearest car comes
	for lane in _place.traffic.lanes:
		var far := 0.0
		while far < lane.length and lane.at(far).origin.distance_to(over) > 1.0:
			far += 0.5
		if far >= lane.length:
			continue
		for moment in 600:
			var near := INF
			for start in lane.starts:
				for tenth in range(int(CROSSING.x * 10.0), int(CROSSING.y * 10.0)):
					near = minf(near, absf(fposmod(start + lane.pace * (moment + tenth) * 0.1, lane.length) - far))
			if near > best.y:
				best = Vector2(moment * 0.1, near)
	return best.x


## A moment of the clock from which nobody is in the way in this lane for the whole shot.
func _free_moment() -> float:
	for moment in 2000:
		var free := true
		for start in _road.starts:
			for tenth in int(LENGTHS[2] * 10.0) + 4:
				var there := fposmod(start + _road.pace * (moment + tenth) * 0.1, _road.length)
				free = free and absf(there - START - SPEED * tenth * 0.1) > CLEAR
		if free:
			return moment * 0.1
	return 0.0
