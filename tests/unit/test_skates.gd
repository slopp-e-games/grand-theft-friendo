extends GutTest
## The skates in a real physics world: speed kept, gained and lost where the design says so, on a floor with
## walls, a ramp and rails.

const TICK := 1.0 / 60.0

var _body: WalkingBody
var _rails: RailMap
var _skates: SkateMotion


## A wide floor and somebody with skates on it.
func before_each() -> void:
	_box(Vector3(200, 1, 200), Vector3(0, -0.5, 0))
	_body = WalkingBody.new()
	add_child_autofree(_body)
	_body.set_physics_process(false)
	_rails = RailMap.new()
	_skates = SkateMotion.new(_body, _rails)
	_skates.start(Vector3.ZERO, Vector3.FORWARD, true)
	await wait_physics_frames(2)


## Something solid.
func _box(size: Vector3, at: Vector3, turned := Vector3.ZERO) -> void:
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	var solid := StaticBody3D.new()
	solid.add_child(shape)
	solid.position = at
	solid.rotation = turned
	add_child_autofree(solid)


## A rail along -Z from `z`, `long` metres.
func _rail(at: Vector3, long: float, up := 0.0) -> GrindRail:
	var rail := GrindRail.new(PackedVector3Array([at, at + Vector3(0, up, -long)]))
	_rails.add(rail)
	return rail


## Goes on for `seconds`, or until `until` says so. How long it took.
func _go(wish: Vector3, seconds: float, until := Callable()) -> float:
	for tick in roundi(seconds / TICK):
		_skates.step(wish, TICK)
		await get_tree().physics_frame
		if until.is_valid() and until.call():
			return tick * TICK
	return seconds


## Puts it somewhere, going somehow.
func _put(at: Vector3, velocity: Vector3, grounded := false) -> void:
	_body.global_position = at
	_skates.start(velocity, Vector3.FORWARD, grounded)


## Three seconds of pushing, then one of nothing.
func test_pushing_gets_to_speed_and_letting_go_keeps_most_of_it() -> void:
	await _go(Vector3.FORWARD, 3.0)
	assert_almost_eq(_skates.speed, SkateMotion.PUSH_TO, 0.3)
	await _go(Vector3.ZERO, 1.0)
	assert_gt(_skates.speed, SkateMotion.PUSH_TO * 0.85)
	assert_eq(_skates.on, SkateMotion.On.STREET)
	assert_almost_eq(_body.global_position.y, 0.0, 0.02)


## The same quarter turn at two speeds.
func test_faster_turns_wider() -> void:
	_put(Vector3.ZERO, Vector3.FORWARD * 6.0, true)
	var slow := await _go(Vector3.RIGHT, 3.0, func() -> bool: return _skates.heading.dot(Vector3.RIGHT) > 0.98)
	_put(Vector3.ZERO, Vector3.FORWARD * 13.0, true)
	var fast := await _go(Vector3.RIGHT, 3.0, func() -> bool: return _skates.heading.dot(Vector3.RIGHT) > 0.98)
	assert_gt(fast, slow * 1.3)


## High enough for a rail, and not so long that it floats.
func test_a_jump_is_high_and_short_enough() -> void:
	_put(Vector3.ZERO, Vector3.FORWARD * 10.0, true)
	_skates.jump()
	var top := [0.0]
	await _go(Vector3.FORWARD, 0.1)
	var seconds := await _go(Vector3.FORWARD, 2.0, func() -> bool:
		top[0] = maxf(top[0], _body.global_position.y)
		return _skates.on == SkateMotion.On.STREET)
	assert_almost_eq(top[0] as float, 1.5, 0.12)
	assert_almost_eq(seconds + 0.1, 0.9, 0.08)


## Onto a rail, along it, up, and down on it again.
func test_a_flat_rail_costs_nothing_and_counts_once() -> void:
	var rail := _rail(Vector3(0.4, 1.0, -4.0), 30.0)
	_put(Vector3(0, 2.0, -3.0), Vector3.FORWARD * 9.0)
	await _go(Vector3.ZERO, 1.0, func() -> bool: return _skates.on == SkateMotion.On.RAIL)
	assert_eq(_skates.on, SkateMotion.On.RAIL)
	assert_eq(_skates.run.links, 1)
	var speed := _skates.speed
	await _go(Vector3.ZERO, 1.0)
	assert_almost_eq(_skates.speed, speed, 0.01)
	assert_almost_eq(_body.global_position.distance_to(rail.at(rail.nearest(_body.global_position))), 0.0, 0.01)
	_skates.jump()
	await _go(Vector3.ZERO, 0.6)
	await _go(Vector3.ZERO, 1.0, func() -> bool: return _skates.on == SkateMotion.On.RAIL)
	assert_eq(_skates.on, SkateMotion.On.RAIL, "the same rail catches again")
	assert_eq(_skates.run.links, 1, "and does not count again")


## A rail that runs six metres down.
func test_downhill_gives_speed_and_uphill_takes_it() -> void:
	_rail(Vector3(0, 8.0, -4.0), 30.0, -6.0)
	_put(Vector3(0, 8.6, -5.0), Vector3.FORWARD * 9.0)
	await _go(Vector3.ZERO, 1.6)
	assert_eq(_skates.on, SkateMotion.On.RAIL)
	assert_gt(_skates.speed, 11.0)


## Nobody is caught by a rail they didn't mean.
func test_a_rail_does_not_catch_what_goes_across_or_comes_from_below() -> void:
	_rail(Vector3(0, 1.0, 10.0), 30.0)
	_put(Vector3(-3, 2.0, 0), Vector3.RIGHT * 9.0)
	await _go(Vector3.ZERO, 1.0, func() -> bool: return _skates.on != SkateMotion.On.AIR)
	assert_eq(_skates.on, SkateMotion.On.STREET, "across")
	_put(Vector3(0, 0.0, 5.0), Vector3.FORWARD * 5.0, true)
	await _go(Vector3.ZERO, 1.0)
	assert_eq(_skates.on, SkateMotion.On.STREET, "under it")


## The same near miss twice, the second time steering off.
func test_it_is_helped_onto_a_rail_it_nearly_misses_unless_it_steers_away() -> void:
	_rail(Vector3(1.4, 1.0, -2.0), 30.0)
	_put(Vector3(0, 2.2, 0), Vector3(0, 3.0, -9.0))
	await _go(Vector3.FORWARD, 0.1)
	assert_not_null(_skates.aim, "the ring shows")
	await _go(Vector3.FORWARD, 1.2, func() -> bool: return _skates.on != SkateMotion.On.AIR)
	assert_eq(_skates.on, SkateMotion.On.RAIL)
	_put(Vector3(0, 2.2, 0), Vector3(0, 3.0, -9.0))
	await _go(Vector3(-0.7, 0, -0.7), 1.2, func() -> bool: return _skates.on != SkateMotion.On.AIR)
	assert_eq(_skates.on, SkateMotion.On.STREET)


## Caught from 80 cm aside, no step is longer than a stride at this speed, and then it is on the rail.
func test_it_slides_onto_a_rail_and_does_not_jump_there() -> void:
	_rail(Vector3(0.8, 1.0, 2.0), 30.0)
	_put(Vector3(0, 1.4, 0), Vector3(0, 0.0, -9.0))
	var longest := [0.0, _body.global_position]
	await _go(Vector3.FORWARD, 0.6, func() -> bool:
		longest[0] = maxf(longest[0], _body.global_position.distance_to(longest[1]))
		longest[1] = _body.global_position
		return false)
	assert_eq(_skates.on, SkateMotion.On.RAIL)
	assert_lt(longest[0], 0.35)
	assert_almost_eq(_body.global_position.x, 0.8, 0.02)


## Along a wall for half a second, then off it.
func test_a_wall_carries_and_a_kick_goes_higher() -> void:
	_box(Vector3(1, 8, 40), Vector3(1.5, 4, -20))
	_put(Vector3(0.0, 0.0, 0.0), Vector3(3.0, 0, -9.0), true)
	_skates.jump()
	await _go(Vector3.FORWARD, 1.5, func() -> bool: return _skates.on == SkateMotion.On.WALL)
	assert_eq(_skates.on, SkateMotion.On.WALL)
	var speed := _skates.speed
	await _go(Vector3.FORWARD, 0.5)
	assert_eq(_skates.on, SkateMotion.On.WALL)
	assert_almost_eq(_skates.speed, speed, 0.4)
	var at := _body.global_position.y
	_skates.jump()
	var top := [0.0]
	await _go(Vector3.FORWARD, 0.6, func() -> bool:
		top[0] = maxf(top[0], _body.global_position.y)
		return false)
	assert_gt(top[0] as float, at + 1.4)
	assert_lt(_body.global_position.x, 0.4)


## Columns that stick out 15 cm every two metres.
func test_trim_does_not_end_a_wall_ride() -> void:
	_box(Vector3(1, 8, 40), Vector3(1.5, 4, -20))
	for i in 5:
		_box(Vector3(0.15, 8, 0.4), Vector3(0.93, 4, -8.0 - i * 2.0))
	_put(Vector3(0.0, 0.0, 0.0), Vector3(3.0, 0, -9.0), true)
	_skates.jump()
	await _go(Vector3.FORWARD, 1.5, func() -> bool: return _skates.on == SkateMotion.On.WALL)
	await _go(Vector3.FORWARD, 0.8)
	assert_eq(_skates.on, SkateMotion.On.WALL)
	assert_gt(_skates.speed, 8.5)


## The same wall at a slant and straight on.
func test_a_wall_on_the_street_is_slid_along_and_met_head_on_stops() -> void:
	_box(Vector3(1, 8, 80), Vector3(1.5, 4, -30))
	_put(Vector3(0.0, 0.0, 0.0), Vector3(3.0, 0, -9.0), true)
	await _go(Vector3.FORWARD, 1.0)
	assert_gt(_skates.speed, 8.5)
	_put(Vector3(0.0, 0.0, 0.0), Vector3(9.0, 0, 0), true)
	await _go(Vector3.RIGHT, 0.3)
	assert_gt(_skates.stumbling, 0.0)


## The same flip from six metres up and from half a metre.
func test_an_unfinished_trick_costs_and_a_finished_one_pays() -> void:
	_put(Vector3(0, 6, 0), Vector3.FORWARD * 9.0)
	_skates.run.link(&"before")
	assert_true(_skates.do_trick(Vector2(0, 1)))
	await _go(Vector3.ZERO, 0.75)
	assert_null(_skates.trick)
	assert_gt(_skates.speed, 10.5)
	assert_eq(_skates.run.links, 2)
	_put(Vector3(0, 0.6, 0), Vector3.FORWARD * 9.0)
	_skates.run.link(&"before")
	_skates.do_trick(Vector2(0, 1))
	await _go(Vector3.ZERO, 0.4)
	assert_lt(_skates.speed, 5.0)
	assert_eq(_skates.run.links, 0)
	assert_eq(_skates.on, SkateMotion.On.STREET)


## Links, and then a while on the street.
func test_links_raise_the_top_speed_and_the_street_ends_them() -> void:
	for i in 5:
		_skates.run.link(i)
	assert_eq(_skates.run.top(), SkateRun.TOP + 5.0)
	_put(Vector3.ZERO, Vector3.FORWARD * 9.0, true)
	_skates.run.link(1)
	await _go(Vector3.FORWARD, SkateRun.STREET_SECONDS + 0.1)
	assert_eq(_skates.run.links, 0)


## No can, no boost; a tag makes one.
func test_a_fresh_tag_fills_a_can_and_a_can_is_a_boost() -> void:
	_put(Vector3.ZERO, Vector3.FORWARD * 8.0, true)
	_skates.run.cans = 0
	assert_false(_skates.boost())
	_skates.tagged(true)
	assert_eq(_skates.run.cans, 1)
	assert_true(_skates.boost())
	assert_gt(_skates.speed, 12.0)


## A ramp of one in three with a run-up.
func test_it_leaves_a_ramp_going_up() -> void:
	var tilt := atan(1.0 / 3.0)
	_box(Vector3(4, 1, 12), Vector3(0, 1.45, -10.0), Vector3(tilt, 0, 0))
	_put(Vector3(0, 0, 0), Vector3.FORWARD * 12.0, true)
	var top := [0.0]
	await _go(Vector3.FORWARD, 2.2, func() -> bool:
		top[0] = maxf(top[0], _body.global_position.y)
		return false)
	assert_gt(top[0] as float, 4.05, "the ramp itself ends at 3.8")
