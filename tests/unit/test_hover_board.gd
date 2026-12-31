extends GutTest
## The hoverboard rides as docs/hoverboard.md says: it slides where skates grip, a held pop goes higher, a wall is a
## ramp there and back, and a slam turns height into speed.

const TICK := 1.0 / 60.0

var _walker: ThirdPersonWalker
var _ways: Traversal
var _board: HoverBoard


## Somebody on a wide floor, with a wall north of it, on a board.
func before_each() -> void:
	EventBus.reset()
	_box(Vector3(300, 1, 300), Vector3(0, -0.5, 0))
	_box(Vector3(60, 30, 1), Vector3(0, 15, -60.5))
	_ways = Ways.of_getting_about()
	_board = _ways.moves().filter(func(move: TraversalMove) -> bool: return move is HoverBoard)[0]
	_walker = ThirdPersonWalker.new()
	_walker.mover = _ways
	add_child_autofree(_walker)
	_walker.set_physics_process(false)
	await wait_physics_frames(2)
	await _go(0.1)
	_ways.press(&"board")
	await _go(0.05)


## A solid box.
func _box(size: Vector3, at: Vector3) -> void:
	var solid := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	solid.add_child(shape)
	add_child_autofree(solid)
	solid.position = at


## Lets time pass with the stick held `push` and the pop held or not, until `until` says so.
func _go(seconds: float, push := Vector2.ZERO, held := false, until := Callable()) -> void:
	for tick in roundi(seconds / TICK):
		_walker.vaulting = held
		_walker.walk(Basis(Vector3.UP, _walker.view_yaw()) * Vector3(push.x, 0.0, -push.y), false, TICK)
		await get_tree().physics_frame
		if until.is_valid() and until.call():
			return


## Puts it there at this speed.
func _put(at: Vector3, flow: Vector3) -> void:
	_walker.global_position = at
	_board.motion.start(flow, Vector3.FORWARD, at.y < 0.05)


## Whether it is on that.
func _is(on: BoardMotion.On) -> bool:
	return _board.motion.on == on


## The motor to its speed, and most of it kept with nothing pushed.
func test_it_glides() -> void:
	await _go(3.0, Vector2(0, 1))
	assert_almost_eq(_board.motion.speed(), BoardMotion.CRUISE, 0.5)
	await _go(2.0)
	assert_gt(_board.motion.speed(), 10.0)


## In a turn the nose is well ahead of the flow, and less so on the charged edge.
func test_it_slides_and_the_edge_digs_in() -> void:
	var slid := []
	for held: bool in [false, true]:
		_put(Vector3(0, 0, 40), Vector3(0, 0, -12))
		await _go(0.8, Vector2(1, 1), held)
		slid.append(rad_to_deg(_board.motion.flow.angle_to(_board.motion.nose)))
	gut.p("slides %.0f degrees, %.0f dug in" % slid)  # slides 34 degrees, 21 dug in
	assert_gt(slid[0], 15.0)
	assert_lt(slid[1], slid[0])


## How high it goes from a tap and from a held pop.
func test_a_held_pop_goes_higher() -> void:
	var high := []
	for held: float in [0.05, 0.8]:
		_put(Vector3(0, 0, 40), Vector3(0, 0, -8))
		await _go(held, Vector2.ZERO, true)
		var top := [0.0]
		await _go(2.0, Vector2.ZERO, false, func() -> bool:
			top[0] = maxf(top[0], _walker.global_position.y)
			return top[0] > 0.2 and _is(BoardMotion.On.STREET))
		high.append(top[0])
	assert_between(high[0], 0.5, 1.2)
	assert_between(high[1], 3.0, 4.2)


## Straight at the wall: up it, and back down with most of the speed, the other way.
func test_a_wall_is_a_ramp_there_and_back() -> void:
	_put(Vector3(0, 0, -45), Vector3(0, 0, -13))
	await _go(2.0, Vector2.ZERO, false, func() -> bool: return _is(BoardMotion.On.WALL))
	assert_true(_is(BoardMotion.On.WALL))
	var top := [0.0]
	await _go(5.0, Vector2.ZERO, false, func() -> bool:
		top[0] = maxf(top[0], _walker.global_position.y)
		return not _is(BoardMotion.On.WALL))
	assert_true(_is(BoardMotion.On.STREET), "down at the foot")
	assert_gt(top[0], 5.0)
	assert_gt(_board.motion.flow.z, 9.0, "and out again")


## From six metres: it comes down at once, faster along than it was, and what stands around flies.
func test_a_slam_turns_height_into_speed() -> void:
	var can := RigidBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3.ONE * 0.5
	can.add_child(shape)
	can.position = Vector3(2.0, 0.3, 19.0)
	add_child_autofree(can)
	_put(Vector3(0, 6, 20), Vector3(0, 0, -6))
	_ways.press(&"skate_trick")
	assert_true(_board.motion.slamming)
	await _go(1.0, Vector2.ZERO, false, func() -> bool: return _is(BoardMotion.On.STREET))
	assert_gt(_board.motion.speed(), 8.0)
	await _go(0.1)
	assert_gt(can.position.y, 0.4)


## Half a turn pays; a quarter costs.
func test_a_landing_across_costs() -> void:
	_put(Vector3(0, 0.2, 40), Vector3(0, 0, -12))
	_board.motion.nose = Vector3.RIGHT
	await _go(0.4, Vector2.ZERO, false, func() -> bool: return _is(BoardMotion.On.STREET))
	assert_lt(_board.motion.speed(), 11.5)


## One is taken off as the other is put on, and another machine shows it from the bytes.
func test_it_and_the_skates_are_never_on_together_and_others_see_it() -> void:
	_ways.press(&"skates")
	await _go(0.1)
	assert_false(_board.worn)
	assert_eq(_ways.current.id, &"skates")
	_ways.press(&"board")
	assert_eq(_ways.current.id, &"board")
	await _go(0.5, Vector2(0, 1), true)
	var seen := TraversalState.new()
	seen.from_bytes(_ways.state.to_bytes(Vector3.ZERO), 0, Vector3.ZERO)
	var figure := WalkerFigure.new()
	add_child_autofree(figure)
	figure.wear_peg_figure()
	figure.fit(1.0)
	TraversalLook.new(figure, _ways.moves()).show(seen, TICK)
	assert_gt(figure.acts.get(&"board_low", 0.0), 0.5)
