extends GutTest
## The skates on the game's own character: the keys reach them, the figure shows them, other moves take over and hand
## back, and another machine sees the same from the bytes that are sent.

const TICK := 1.0 / 60.0

var _walker: ThirdPersonWalker
var _ways: Traversal
var _skates: StreetSkates


## Somebody on a wide floor, with skates.
func before_each() -> void:
	EventBus.reset()
	var solid := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(300, 1, 300)
	solid.add_child(shape)
	solid.position.y = -0.5
	add_child_autofree(solid)
	_ways = Ways.of_getting_about()
	_skates = _ways.moves().filter(func(move: TraversalMove) -> bool: return move is StreetSkates)[0]
	_walker = ThirdPersonWalker.new()
	_walker.mover = _ways
	add_child_autofree(_walker)
	_walker.set_physics_process(false)
	await wait_physics_frames(2)
	await _go(0.1)


## Lets time pass with the stick held `push` (x right, y ahead).
func _go(seconds: float, push := Vector2.ZERO, running := false) -> void:
	for tick in roundi(seconds / TICK):
		var way := Basis(Vector3.UP, _walker.view_yaw()) * Vector3(push.x, 0.0, -push.y)
		_walker.walk(way, running, TICK)
		await get_tree().physics_frame


## Holds jump for a moment.
func _jump() -> void:
	_walker.vaulting = true
	await _go(TICK)
	_walker.vaulting = false


## On, up to speed, off again.
func test_the_key_puts_them_on_and_takes_them_off() -> void:
	_ways.press(&"skates")
	await _go(2.5, Vector2(0, 1))
	assert_eq(_ways.current, _skates)
	assert_gt(_walker.velocity.length(), 8.0, "faster than anybody runs")
	assert_almost_eq(_walker.global_position.y, 0.0, 0.03)
	_ways.press(&"skates")
	await _go(1.5)
	assert_null(_ways.current)
	assert_lt(_walker.velocity.length(), 0.5)


## The ankles are as far up as the wheels lift them.
func test_the_wheels_are_on_the_ground_and_the_feet_in_the_pose() -> void:
	_ways.press(&"skates")
	await _go(1.0)
	var skeleton := _walker.figure.skeleton
	for bone: String in ["foot_l", "foot_r"]:
		var ankle := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin
		var stands := skeleton.get_bone_global_rest(skeleton.find_bone(bone)).origin.y * skeleton.global_basis.get_scale().y
		assert_almost_eq(ankle.y - stands, SkateGear.LIFT, 0.02, bone)


## Each key does its one thing, once.
func test_jump_boost_and_trick_reach_them() -> void:
	_ways.press(&"skates")
	await _go(1.5, Vector2(0, 1))
	var before := _skates.motion.speed
	await _go(TICK, Vector2(0, 1), true)
	assert_gt(_skates.motion.speed, before + 3.0, "a can is a boost")
	await _go(0.1, Vector2(0, 1), true)
	assert_eq(_skates.motion.run.cans, 0, "one press, one can")
	await _jump()
	assert_eq(_skates.motion.on, SkateMotion.On.AIR)
	_ways.press(&"skate_trick")
	assert_not_null(_skates.motion.trick)


## Fly out of the skates, stop, and be on them again.
func test_other_moves_take_over_and_hand_back() -> void:
	_ways.press(&"skates")
	await _go(1.5, Vector2(0, 1))
	_ways.press(&"flight")
	await _go(0.5, Vector2(0, 1))
	assert_eq(_ways.current.id, &"flight")
	_ways.stop()
	await _go(TICK * 2)
	assert_eq(_ways.current, _skates, "still worn")
	_ways.allow(&"skates", false)
	await _go(TICK * 2)
	assert_ne(_ways.current, _skates, "taken away")


## A second figure, fed only the bytes that go over the network.
func test_another_machine_sees_the_same() -> void:
	var figure := WalkerFigure.new()
	add_child_autofree(figure)
	figure.wear_peg_figure()
	var look := TraversalLook.new(figure, Ways.of_getting_about().moves())
	var seen := TraversalState.new()
	_ways.press(&"skates")
	await _go(1.5, Vector2(0, 1))
	await _jump()
	_skates.motion.do_trick(Vector2(0, 1))
	for tick in 40:
		await _go(TICK, Vector2(0, 1))
		seen.from_bytes(_ways.state.to_bytes(_walker.global_position), 0, _walker.global_position)
		seen.attitude = _ways.state.attitude
		seen.velocity = _walker.velocity
		figure.global_position = _walker.global_position
		look.show(seen, TICK)
		figure.tick(TICK, 0.0, _walker.grounded, 0.0, 0.0)
		assert_eq(figure.acts, _walker.figure.acts)
		if tick == 20:
			assert_true(figure.acts.has(&"skate_ball"))
			assert_lt((figure.model.global_basis.y).dot(_walker.figure.model.global_basis.y), 1.001)
			assert_almost_eq(figure.model.global_basis.get_rotation_quaternion().angle_to(
					_walker.figure.model.global_basis.get_rotation_quaternion()), 0.0, 0.3)
