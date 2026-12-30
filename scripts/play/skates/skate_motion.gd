class_name SkateMotion
extends RefCounted
## Skating: the street, the air, rails and walls, for a body on two feet. Owns: how fast and which way it goes, and
## what it is on. It moves the `WalkingBody` it is given and knows nothing of keys, looks or the network; the engine
## finds what is in the way. What there is to grind is the `RailMap`'s, what is going well the `SkateRun`'s.
## Call `step` once every physics step while the skates are on. Lengths are metres, times seconds.

enum On { STREET, AIR, RAIL, WALL }

## Pushing gets it this fast on the flat; more than that has to come from somewhere else.
const PUSH_TO := 10.0
const PUSH := 9.0
## Slowing down each second: rolling, over what pushing gives, over the top speed, and pulling back.
const ROLL_SLOWS := 1.2
const FAST_SLOWS := 0.7
const OVER_TOP_SLOWS := 4.0
const BRAKE := 14.0
## How sharply it turns: this much sideways pull, and never faster than this a second.
const GRIP := 26.0
const TURN_MOST := 5.0
## Heavier than the walker's, or jumps at this speed float.
const GRAVITY := 15.0
const JUMP := 6.7
const AIR_TURN := 1.4
const AIR_PUSH := 6.0
## Hills give and take this share of gravity.
const HILL := 0.65
## The least on a rail, so that nobody is stuck on one, and the hop off its end.
const RAIL_LEAST := 5.0
const RAIL_END_UP := 1.0
const HOP_ASIDE := 4.5
## Caught from a little aside, it slides onto the rail at this rate (1/s), or it would jump there.
const ONTO_RAIL_RATE := 18.0
## Metres a second aside that it is helped toward the rail it is on the way to.
const HELP := 2.5
## What landing across a rail costs, at the most.
const ACROSS_COSTS := 0.15
## Walls: how fast it must go, how far off the wall it keeps, for how long, and how it falls meanwhile.
const WALL_FROM := 5.0
const WALL_REACH := 0.75
const WALL_OFF := 0.42
const WALL_SECONDS := 1.4
const WALL_GRAVITY := 5.5
const WALL_UP := 2.6
const WALL_JUMP := 7.4
const WALL_JUMP_OUT := 5.0
## A wall met straighter than this stops it.
const HEAD_ON := 0.87
const HEAD_ON_FROM := 6.0
const KICK_BACK_SECONDS := 0.25
const BOOST := 6.0
const BOOST_OVER := 2.0
const TAG_PAYS := 0.5
## Seconds a jump still counts after an edge, and before a landing.
const LATE_JUMP := 0.12
const EARLY_JUMP := 0.15
## After leaving a rail it does not catch that same one for a moment.
const SAME_RAIL_AFTER := 0.3
## Down on the street faster than this is a stumble: a fall of ten metres.
const TOO_HARD := 17.0
const STUMBLE_SECONDS := 0.55
const STUMBLE_KEEPS := 0.5

var body: WalkingBody
var rails: RailMap
var run := SkateRun.new()

var on := On.AIR
## Level, 1 long: which way it goes.
var heading := Vector3.FORWARD
var speed := 0.0
## Up and down.
var rising := 0.0
var rail: RailMap.Catch
## In the air, the rail it will come down on, or null: what the ring shows.
var aim: RailMap.Catch
## Out of the wall it rides or last touched.
var wall_normal := Vector3.ZERO
## The trick being done, and how much of it is, 0 to 1.
var trick: SkateTricks.Trick
var trick_done := 0.0
## Seconds left of a stumble.
var stumbling := 0.0
## 1 as a can is used, and gone in half a second: for whoever shows it.
var boosting := 0.0
## Radians a second it turns, for the lean.
var turning := 0.0

var _jump_asked := 0.0
var _may_jump := 0.0
var _wall_left := 0.0
var _kick_back := 0.0
## How far from the rail it was as it caught it, gone in a few steps.
var _beside_rail := Vector3.ZERO
var _left_rail: GrindRail
var _left_ago := 0.0
var _slope := 0.0


## Skates for `p_body`, on `p_rails`.
func _init(p_body: WalkingBody, p_rails: RailMap) -> void:
	body = p_body
	rails = p_rails


## Takes over from whatever moved the body before.
func start(velocity: Vector3, facing: Vector3, grounded: bool) -> void:
	var level := Vector3(velocity.x, 0.0, velocity.z)
	speed = level.length()
	heading = level / speed if speed > 0.5 else facing
	rising = 0.0 if grounded else velocity.y
	on = On.STREET if grounded else On.AIR
	rail = null
	trick = null
	stumbling = 0.0
	_slope = 0.0
	run.lose()


## The way it moves, all told.
func velocity() -> Vector3:
	if on == On.RAIL:
		return rail.rail.way(rail.along) * rail.heading * speed
	return heading * speed + Vector3.UP * rising


## Asks for a jump; kept a moment for a landing.
func jump() -> void:
	_jump_asked = EARLY_JUMP


## Starts the trick that `stick` picks (x right, y ahead). False unless it is in the air with none going.
func do_trick(stick: Vector2) -> bool:
	if on != On.AIR or trick != null or stumbling > 0.0:
		return false
	trick = SkateTricks.pick(stick)
	trick_done = 0.0
	return true


## Uses a can to go faster at once. False when there is none.
func boost() -> bool:
	if stumbling > 0.0 or not run.use_can():
		return false
	boosting = 1.0
	speed = minf(speed + BOOST, maxf(run.top() + BOOST_OVER, speed))
	if on == On.AIR:
		rising = maxf(rising, 1.5)
	return true


## A tag was put on a wall in passing; `fresh` when nobody's was near.
func tagged(fresh: bool) -> void:
	if fresh:
		run.fill()
		_gain(TAG_PAYS)


## One physics step. `wish` is the way the player wants to go: world space, level, at most 1 long.
func step(wish: Vector3, delta: float) -> void:
	_jump_asked -= delta
	_may_jump -= delta
	_kick_back -= delta
	_left_ago += delta
	var was := heading
	stumbling = maxf(stumbling - delta, 0.0)
	boosting = maxf(boosting - delta * 2.0, 0.0)
	match on:
		On.STREET:
			_roll(wish, delta)
		On.AIR:
			_fly(wish, delta)
		On.RAIL:
			_grind(wish, delta)
		On.WALL:
			_ride_wall(delta)
	if on != On.AIR:
		aim = null
	_go_on_with_trick(delta)
	turning = was.signed_angle_to(heading, Vector3.UP) / delta if on != On.WALL else 0.0


# --- The street ---


## Rolls on the ground, or off its edge.
func _roll(wish: Vector3, delta: float) -> void:
	_steer(wish, delta)
	run.roll(delta)
	speed = maxf(speed - _slope * GRAVITY * HILL * delta, 0.0)
	if _jump_asked > 0.0:
		_leave(JUMP + maxf(_slope * speed, 0.0))
		return
	var before := body.global_position
	_slide(heading * speed + Vector3.UP * _slope * speed, delta)
	var gone := Vector2(body.global_position.x - before.x, body.global_position.z - before.z).length()
	# Going up, it leaves the top of a ramp; going down, it stays on the ground.
	var down := 0.12 if _slope > 0.05 else 0.3 + gone * 0.5
	var ground := body.ground_below(down)
	if is_nan(ground):
		on = On.AIR
		rising = maxf(_slope, 0.0) * speed
		_may_jump = LATE_JUMP
		run.leave_street()
		return
	if gone > 0.01:
		_slope = lerpf(_slope, clampf((ground - before.y) / gone, -1.0, 1.0), 1.0 - exp(-14.0 * delta))
	body.global_position.y = ground


## Turns toward `wish` as sharply as this speed allows, and pushes, rolls or brakes.
func _steer(wish: Vector3, delta: float) -> void:
	var asked := wish.length()
	var ahead := heading.dot(wish)
	if asked < 0.1 or stumbling > 0.0:
		speed = maxf(speed - (ROLL_SLOWS if speed <= PUSH_TO else FAST_SLOWS) * delta, 0.0)
	elif speed < 1.0:
		heading = wish / asked
		speed += PUSH * delta
	elif ahead < -0.6 * asked:
		speed = maxf(speed - BRAKE * delta, 0.0)
	else:
		var off := heading.signed_angle_to(wish, Vector3.UP)
		var most := minf(GRIP / speed, TURN_MOST) * delta
		heading = heading.rotated(Vector3.UP, clampf(off, -most, most)).normalized()
		if speed < PUSH_TO:
			# Hardest at the start, and less as it nears what legs can do.
			speed = minf(speed + PUSH * asked * (1.0 - 0.7 * speed / PUSH_TO) * delta, PUSH_TO)
		else:
			speed -= FAST_SLOWS * delta
	_hold_to_top(delta)


# --- The air ---


## Off the ground with this much up.
func _leave(up: float) -> void:
	on = On.AIR
	rising = up
	_jump_asked = 0.0
	_may_jump = 0.0
	run.leave_street()


## Falls, steers a little, and finds what it lands on.
func _fly(wish: Vector3, delta: float) -> void:
	if _jump_asked > 0.0 and _may_jump > 0.0:
		_leave(maxf(JUMP, rising))
	elif _jump_asked > 0.0 and _kick_back > 0.0:
		_kick_off(wall_normal, wall_normal)
		return
	rising -= GRAVITY * delta
	if wish.length() > 0.1 and stumbling <= 0.0:
		if speed < 3.0:
			var level := (heading * speed + wish * AIR_PUSH * delta)
			speed = level.length()
			heading = level.normalized() if speed > 0.01 else heading
		else:
			var most := AIR_TURN * delta
			heading = heading.rotated(Vector3.UP, clampf(heading.signed_angle_to(wish, Vector3.UP), -most, most)).normalized()
	_hold_to_top(delta)
	var before := body.global_position
	var going := heading
	var but := _left_rail if _left_ago < SAME_RAIL_AFTER else null
	aim = rails.on_the_way(before, velocity(), GRAVITY, but) if speed > 1.0 else null
	var hit := _slide(velocity() + _help(wish), delta)
	var caught := rails.catch_between(before, body.global_position, but) if rising <= 0.0 else null
	if caught != null:
		_land_on(caught)
		return
	if rising <= 0.0:
		var ground := body.ground_below(0.02)
		if not is_nan(ground):
			body.global_position.y = ground
			_land()
			return
	if hit != Vector3.ZERO and _meets_head_on(hit, going):
		wall_normal = hit
		_kick_back = KICK_BACK_SECONDS
		speed *= 0.3
		return
	_find_wall(going)


## Sideways toward the rail that `aim` found, unless the player steers away from it.
func _help(wish: Vector3) -> Vector3:
	if aim == null or stumbling > 0.0:
		return Vector3.ZERO
	var right := heading.cross(Vector3.UP)
	var place := body.global_position + heading * speed * aim.seconds
	var off := (aim.rail.at(aim.along) - place).dot(right)
	if wish.dot(right) * signf(off) < -0.3:
		return Vector3.ZERO
	return right * clampf(off / maxf(aim.seconds, 0.05), -HELP, HELP)


## Feet on the street. From too high the knees give.
func _land() -> void:
	on = On.STREET
	if rising < -TOO_HARD:
		stumble()
	rising = 0.0
	_slope = 0.0
	_finish_trick()


# --- Rails ---


## Feet on a rail: the speed stays, less a little for coming in across it.
func _land_on(caught: RailMap.Catch) -> void:
	rail = caught
	on = On.RAIL
	var way := rail.rail.way(rail.along) * rail.heading
	var level := Vector3(way.x, 0.0, way.z).normalized()
	speed *= 1.0 - ACROSS_COSTS * clampf(heading.angle_to(level) / RailMap.ACROSS, 0.0, 1.0)
	# What it fell with is not lost where the rail runs down.
	speed = maxf(speed + maxf(rising * way.y, 0.0), RAIL_LEAST)
	heading = level
	rising = 0.0
	_beside_rail = body.global_position - rail.rail.at(rail.along)
	if not _finish_trick():
		return
	_gain(run.link(rail.rail))


## Along the rail. Flat ones cost nothing.
func _grind(wish: Vector3, delta: float) -> void:
	var line := rail.rail
	var way := line.way(rail.along) * rail.heading
	speed = maxf(speed - way.y * GRAVITY * HILL * delta, RAIL_LEAST)
	if wish.dot(heading) < -0.6:
		speed = maxf(speed - BRAKE * 0.5 * delta, RAIL_LEAST)
	_hold_to_top(delta)
	if _jump_asked > 0.0:
		_hop_off(wish, way)
		return
	rail.along += rail.heading * speed * delta
	if not line.has(rail.along):
		_let_go()
		_may_jump = LATE_JUMP
		rising = way.y * speed + RAIL_END_UP
		return
	if line.closed:
		rail.along = fposmod(rail.along, line.length)
	_beside_rail *= exp(-ONTO_RAIL_RATE * delta)
	body.global_position = line.at(rail.along) + _beside_rail
	body.velocity = way * speed
	var level := Vector3(way.x, 0.0, way.z)
	if level.length() > 0.05:
		heading = level.normalized()


## Jumps off, to the side the player steers.
func _hop_off(wish: Vector3, way: Vector3) -> void:
	_let_go()
	var right := heading.cross(Vector3.UP)
	var aside := wish.dot(right)
	var level := heading * speed * Vector2(way.x, way.z).length() + right * (HOP_ASIDE * aside if absf(aside) > 0.3 else 0.0)
	speed = maxf(level.length(), 0.01)
	heading = level / speed
	_leave(JUMP + way.y * speed)


## Off the rail, which is remembered so as not to be caught at once.
func _let_go() -> void:
	_left_rail = rail.rail
	_left_ago = 0.0
	rail = null
	on = On.AIR


# --- Walls ---


## Looks to both sides for a wall that runs the way it goes, and gets on it.
func _find_wall(going: Vector3) -> void:
	if speed < WALL_FROM or trick != null or stumbling > 0.0:
		return
	for side: float in [1.0, -1.0]:
		var aside := going.cross(Vector3.UP) * side
		var hit := _feel(aside + going * 0.5, WALL_REACH * 1.12)
		if hit.is_empty() or absf(hit.normal.y) > 0.3:
			continue
		var out := Vector3(hit.normal.x, 0.0, hit.normal.z).normalized()
		# Going away from it, or straight at it, is no ride. The one just left only counts again after a while.
		if going.dot(out) > 0.1 or going.dot(out) < -HEAD_ON or out.is_equal_approx(wall_normal) and _left_ago < 0.6:
			continue
		wall_normal = out
		on = On.WALL
		_wall_left = WALL_SECONDS
		rising = maxf(rising * 0.5, WALL_UP)
		heading = (going - out * going.dot(out)).normalized()
		_gain(run.link(Vector3i((out * 8.0).round()) + Vector3i(0, hash(hit.collider_id) % 1000, 0)))
		return


## Along the wall, sinking slowly, until it ends, the time is up or it jumps.
func _ride_wall(delta: float) -> void:
	_wall_left -= delta
	rising -= WALL_GRAVITY * delta
	if _jump_asked > 0.0:
		_kick_off(wall_normal, heading * speed)
		return
	var hit := _feel(-wall_normal, WALL_REACH + 0.25)
	if hit.is_empty() or _wall_left <= 0.0 or speed < WALL_FROM * 0.6:
		_off_wall()
		return
	var off: float = (body.global_position - hit.position).dot(wall_normal)
	var before := body.global_position
	var blocked := _slide(heading * speed + Vector3.UP * rising + wall_normal * (WALL_OFF - off) * 8.0, delta)
	if blocked != Vector3.ZERO and blocked.dot(heading) < -0.5:
		_off_wall()
		return
	var caught := rails.catch_between(before, body.global_position) if rising <= 0.0 else null
	if caught != null:
		_land_on(caught)
		return
	if rising <= 0.0:
		var ground := body.ground_below(0.02)
		if not is_nan(ground):
			body.global_position.y = ground
			_land()


## The wall is over.
func _off_wall() -> void:
	on = On.AIR
	_left_ago = 0.0
	_may_jump = LATE_JUMP


## Kicks away from a wall: up, out, and on the way it went.
func _kick_off(out: Vector3, along: Vector3) -> void:
	var level := Vector3(along.x, 0.0, along.z) + out * WALL_JUMP_OUT
	# The kick turns it; it does not add speed.
	var fast := maxf(speed, WALL_JUMP_OUT)
	heading = level.normalized()
	speed = fast
	_kick_back = 0.0
	_leave(WALL_JUMP)
	_left_ago = 0.0


## The nearest solid thing that way from the middle of the body, or nothing.
func _feel(way: Vector3, reach: float) -> Dictionary:
	var from := body.global_position + Vector3.UP * 0.9
	var ray := PhysicsRayQueryParameters3D.create(from, from + way.normalized() * reach, 1, [body.get_rid()])
	return body.get_world_3d().direct_space_state.intersect_ray(ray)


# --- All of it ---


## Moves the body, past what it meets at a slant with its speed kept. The wall it met, or zero.
func _slide(wanted: Vector3, delta: float) -> Vector3:
	body.fly_on(wanted, delta)
	var met := Vector3.ZERO
	for i in body.get_slide_collision_count():
		var hit := body.get_slide_collision(i)
		var normal := hit.get_normal()
		if normal.y < -0.5 and rising > 0.0:
			rising = 0.0
		if hit.get_collider() is RigidBody3D or absf(normal.y) > 0.5:
			continue
		var out := Vector3(normal.x, 0.0, normal.z).normalized()
		if heading.dot(out) > -0.02:
			continue
		met = out
		var into := -heading.dot(out)
		if on == On.STREET and into > HEAD_ON:
			if speed > HEAD_ON_FROM:
				stumble()
			speed *= 0.4
			heading = heading.bounce(out)
		elif into <= HEAD_ON:
			heading = (heading + out * into).normalized()
			speed *= 1.0 - 0.3 * into * into
	return met


## Whether it goes into a wall too straight and too fast to ride it.
func _meets_head_on(out: Vector3, going: Vector3) -> bool:
	return -going.dot(out) > HEAD_ON and speed > HEAD_ON_FROM


## Half the speed and all the links, and the skates have the player for a moment. It keeps rolling.
func stumble() -> void:
	stumbling = STUMBLE_SECONDS
	speed *= STUMBLE_KEEPS
	trick = null
	run.lose()


## More speed, as far as the top goes.
func _gain(more: float) -> void:
	if speed < run.top():
		speed = minf(speed + more, run.top())


## What is over the top speed goes away by itself.
func _hold_to_top(delta: float) -> void:
	if speed > run.top():
		speed = maxf(speed - OVER_TOP_SLOWS * delta, run.top())


## Time passes for the trick; done, it pays.
func _go_on_with_trick(delta: float) -> void:
	if trick == null:
		return
	trick_done += delta / trick.seconds
	if trick_done >= 1.0:
		var pays := run.trick(trick.id, trick.pays)
		trick = null
		_gain(pays)


## Lands in the middle of a trick: nearly done is done, less is a stumble. False for a stumble.
func _finish_trick() -> bool:
	if trick == null:
		return true
	if trick_done < SkateTricks.NEARLY:
		stumble()
		return false
	var pays := run.trick(trick.id, trick.pays)
	trick = null
	_gain(pays)
	return true
