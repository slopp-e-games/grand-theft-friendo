class_name BoardMotion
extends RefCounted
## How the hoverboard rides, for a body on two feet. It touches nothing, so it has no grip: the nose points one way
## and the board still goes another, until the edge is dug in. Walls are ramps to it, and height is speed.
## Owns: where the nose points, where it flows, and what it is on. It moves the `WalkingBody` it is given and knows
## nothing of keys, looks or the network. Call `step` once every physics step while it is ridden. Metres and seconds.

enum On { STREET, AIR, RAIL, WALL }

## The motor gets it this fast on the flat; the most it ever does.
const CRUISE := 11.5
const THRUST := 6.5
const MOST := 24.0
## Slowing down each second: gliding, over what the motor gives, and with the tail down.
const GLIDE_SLOWS := 0.35
const FAST_SLOWS := 0.6
const BRAKE := 11.0
## The nose turns this fast, slow and at speed, and the body takes a moment to lean into it.
const TURN_SLOW := 2.9
const TURN_FAST := 1.9
const LEAN_RATE := 5.5
## How fast the flow comes round to the nose: gliding, and with the edge dug in. Sideways costs speed.
const GRIP := 1.5
const GRIP_DUG := 3.2
const SCRUB := 3.0
## A pop: tapped, and charged for this long. A tight carve on the charged edge kicks out faster.
const POP_LEAST := 4.6
const POP_MOST := 10.5
const CHARGE_SECONDS := 0.7
const CARVE_PAYS := 2.5
const CARVE_FULL := deg_to_rad(80.0)
const GRAVITY := 15.0
## In the air: the drift to a side, and the spin.
const AIR_DRIFT := 5.0
const SPIN := 7.0
const SPIN_GAIN := 22.0
const SPIN_PAYS := 1.1
## Landing this far off the way it goes is still straight; past the second it nearly throws.
const STRAIGHT := deg_to_rad(35.0)
const SIDEWAYS := deg_to_rad(62.0)
const WOBBLE_SECONDS := 0.5
## The slam: down this fast at least, and what each metre of it pays.
const SLAM := 20.0
const SLAM_PAYS := 0.6
const SLAM_MOST := 8.0
## Walls: what it takes to go up one, how far off it the body keeps, what pulls it back down.
const WALL_FROM := 6.0
const WALL_INTO := 3.5
const WALL_HIGH := 2.1
const WALL_OFF := 1.12
const WALL_PULL := 10.5
const WALL_THRUST := 3.0
const WALL_GRIP := 2.8
const WALL_TURN := 3.2
## Seconds it goes on over a window or a doorway in the wall.
const WALL_GAP := 0.22
const WALL_SET_BACK := 2.0
## How much further out it swings round what sticks out.
const ROUND_IT := 1.4
const RAIL_LEAST := 6.0
const RAIL_PULLS := 2.0
const RAIL_TO := 18.0
const HOP_ASIDE := 4.5
const ONTO_RAIL_RATE := 18.0
const SAME_RAIL_AFTER := 0.3
## A can of paint burns this long and pushes this hard.
const BURN_SECONDS := 1.1
const BURN := 11.0
const TAG_PAYS := 0.5

var body: WalkingBody
var rails: RailMap
## Only its cans: links are the skates' game.
var run := SkateRun.new()

var on := On.AIR
## Where it goes, and how fast. Level on the street, along the wall on a wall.
var flow := Vector3.ZERO
## Where the nose points, 1 long, and what is up to the board: out of what it hovers over.
var nose := Vector3.FORWARD
var up := Vector3.UP
## -1 left to 1 right.
var lean := 0.0
## 0 to 1, while the pop is held.
var charge := 0.0
var charging := false
var slamming := false
## 1 as a slam lands and gone in half a second; and how many metres it came down.
var quake := 0.0
var quake_from := 0.0
var wobbling := 0.0
var burning := 0.0
var braking := false
var rail: RailMap.Catch
## In the air, the rail it will come down on, or null.
var aim: RailMap.Catch

var _slope := 0.0
var _carved := 0.0
var _spin := 0.0
var _spun := 0.0
var _slam_from := 0.0
var _gap := 0.0
var _out := 0.0
var _beside_rail := Vector3.ZERO
var _left_rail: GrindRail
var _left_ago := 0.0


## A board for `p_body`, on `p_rails`.
func _init(p_body: WalkingBody, p_rails: RailMap) -> void:
	body = p_body
	rails = p_rails


## Takes over from whatever moved the body before.
func start(velocity: Vector3, facing: Vector3, grounded: bool) -> void:
	on = On.STREET if grounded else On.AIR
	flow = Vector3(velocity.x, 0.0 if grounded else velocity.y, velocity.z)
	var way := _level(flow)
	nose = way.normalized() if way.length() > 1.0 else facing
	up = Vector3.UP
	rail = null
	slamming = false
	charging = false
	charge = 0.0
	lean = 0.0
	wobbling = 0.0
	burning = 0.0
	_slope = 0.0
	_spin = 0.0
	_spun = 0.0


## All of its speed.
func speed() -> float:
	return flow.length()


## The way it moves, all told.
func velocity() -> Vector3:
	return flow + Vector3.UP * _slope * flow.length() if on == On.STREET else flow


## The level way it goes, 1 long; the nose's while it stands.
func heading() -> Vector3:
	var way := _level(flow)
	if way.length() < 1.0:
		way = _level(nose)
	return way.normalized() if way.length() > 0.01 else Vector3.FORWARD


## Straight down, from anywhere in the air. False on anything else.
func slam() -> bool:
	if on != On.AIR or slamming:
		return false
	slamming = true
	_slam_from = body.global_position.y
	flow.y = minf(flow.y, -SLAM)
	return true


## Burns a can. False when there is none.
func burn() -> bool:
	if burning > 0.0 or not run.use_can():
		return false
	burning = BURN_SECONDS
	return true


## A tag was put on a wall in passing; `fresh` when nobody's was near.
func tagged(fresh: bool) -> void:
	if fresh:
		run.fill()
		_gain(TAG_PAYS)


## One physics step. `stick` is what the player pushes, x right and y ahead; `held` whether the pop is held; `right`
## is the right-hand side of the view, for walls.
func step(stick: Vector2, held: bool, right: Vector3, delta: float) -> void:
	_left_ago += delta
	wobbling = maxf(wobbling - delta, 0.0)
	burning = maxf(burning - delta, 0.0)
	quake = maxf(quake - delta * 2.0, 0.0)
	lean = move_toward(lean, stick.x if wobbling <= 0.0 else 0.0, LEAN_RATE * delta)
	braking = false
	aim = null
	var pops := charging and not held
	charging = held and on != On.AIR
	charge = minf(charge + delta / CHARGE_SECONDS, 1.0) if charging else charge
	if burning > 0.0:
		var push := flow.normalized() if flow.length() > 2.0 else nose
		flow += (_level(push).normalized() if on == On.AIR and not slamming else push) * BURN * delta
	match on:
		On.STREET:
			_glide(stick, pops, delta)
		On.AIR:
			_fly(stick, delta)
		On.RAIL:
			_grind(stick, right, pops, delta)
		On.WALL:
			_climb(stick, right, pops, delta)
	if pops:
		charge = 0.0
		_carved = 0.0
	if flow.length() > MOST and not slamming:
		flow = flow.limit_length(maxf(flow.length() - 8.0 * delta, MOST))
	up = up.slerp(Vector3.UP, 1.0 - exp(-7.0 * delta)) if on != On.WALL and up.dot(Vector3.UP) > -0.99 else up


# --- The street ---


## Over the ground: carves, and goes up what stands in the way.
func _glide(stick: Vector2, pops: bool, delta: float) -> void:
	var fast := flow.length()
	var turn := lerpf(TURN_SLOW, TURN_FAST, clampf(fast / 18.0, 0.0, 1.0)) * (1.4 if charging else 1.0)
	nose = nose.rotated(Vector3.UP, -lean * turn * delta).normalized()
	if stick.y > 0.1 and flow.dot(nose) < CRUISE and wobbling <= 0.0:
		flow += nose * THRUST * stick.y * delta
	elif stick.y < -0.3 and fast > 0.0:
		braking = true
		flow = flow.limit_length(maxf(fast - BRAKE * delta, 0.0))
	_come_round(GRIP_DUG if charging else GRIP, Vector3.UP, delta)
	fast = flow.length()
	flow = flow.limit_length(maxf(fast - (GLIDE_SLOWS if fast <= CRUISE else FAST_SLOWS) * delta - _slope * GRAVITY * 0.65 * delta, 0.0)) \
			if _slope > -0.02 or fast < 0.1 else flow * (1.0 - _slope * GRAVITY * 0.65 * delta / fast)
	if pops:
		_gain(CARVE_PAYS * clampf(_carved / CARVE_FULL, 0.0, 1.0))
		_leave(lerpf(POP_LEAST, POP_MOST, charge) + maxf(_slope, 0.0) * fast)
		return
	if _goes_up_a_wall():
		return
	var before := body.global_position
	_slide(flow + Vector3.UP * _slope * fast, delta)
	var gone := _level(body.global_position - before).length()
	var ground := body.ground_below(0.12 if _slope > 0.05 else 0.3 + gone * 0.5)
	if is_nan(ground):
		on = On.AIR
		flow.y = maxf(_slope, 0.0) * fast
		_spun = 0.0
		return
	if gone > 0.01:
		_slope = lerpf(_slope, clampf((ground - before.y) / gone, -1.0, 1.0), 1.0 - exp(-14.0 * delta))
	body.global_position.y = ground


## Brings the flow round toward the nose, faster the more it slides, for some of its speed.
func _come_round(grip: float, about: Vector3, delta: float) -> void:
	var fast := flow.length()
	if fast < 0.5:
		flow = nose * maxf(flow.dot(nose), 0.0)
		return
	var off := flow.signed_angle_to(nose, about)
	if absf(off) > deg_to_rad(110.0):
		# Backwards is forwards on a board with two ends.
		nose = -nose
		off = flow.signed_angle_to(nose, about)
	var most := grip * (0.5 + 1.6 * absf(sin(off))) * delta
	var turned := clampf(off, -most, most)
	flow = flow.rotated(about, turned)
	if charging:
		_carved += absf(turned)
	flow = flow.limit_length(maxf(fast - SCRUB * absf(sin(off)) * delta, 0.0))


## Looks ahead for a wall that is tall enough, met squarely enough, and turns up it. The nearer the faster.
func _goes_up_a_wall() -> bool:
	var level := _level(flow)
	if level.length() < WALL_FROM:
		return false
	var way := level.normalized()
	var reach := WALL_OFF + level.length() * 0.05
	var hit := _feel(way, reach, 0.9)
	if hit.is_empty() or absf(hit.normal.y) > 0.35 or hit.collider is RigidBody3D:
		return false
	var out := _level(hit.normal).normalized()
	var into := -level.dot(out)
	if into < WALL_INTO or _feel(-out, reach + 0.6, WALL_HIGH).is_empty():
		return false
	var along := level + out * into
	flow = along + Vector3.UP * (into * 0.95 + maxf(flow.y, 0.0))
	nose = flow.normalized()
	_get_on(out)
	return true


## On the wall that looks out this way.
func _get_on(out: Vector3) -> void:
	on = On.WALL
	up = out
	_gap = 0.0
	_out = 0.0
	slamming = false
	_slope = 0.0


# --- Walls ---


## Over a wall as over the ground, with everything pulling back down. Over the top it flies on, at the foot it is
## back on the street with the speed it came down with.
func _climb(stick: Vector2, right: Vector3, pops: bool, delta: float) -> void:
	var high := (Vector3.UP - up * up.y).normalized()
	# Here the stick points where to go as the player sees it: the board itself has turned on its side.
	# Once it falls, up is no way to go any more, or it would never come down.
	var asked := (right - up * right.dot(up)) * stick.x + high * (stick.y if flow.y > 0.5 else minf(stick.y, 0.0))
	if flow.y <= 0.5:
		asked += flow.normalized() * 0.8
	var toward := asked if asked.length() > 0.2 and wobbling <= 0.0 else flow
	if toward.length() > 0.2:
		var off := nose.signed_angle_to(toward.normalized(), up)
		nose = nose.rotated(up, clampf(off, -WALL_TURN * delta, WALL_TURN * delta))
	nose = (nose - up * nose.dot(up)).normalized()
	flow -= high * WALL_PULL * delta
	if stick.y > 0.1 and flow.y > 0.0:
		flow += high * WALL_THRUST * stick.y * delta
	if flow.length() > 2.5:
		_come_round(WALL_GRIP, up, delta)
	if pops:
		flow += up * lerpf(4.0, 7.5, charge) + Vector3.UP * lerpf(2.0, 5.0, charge)
		_fall_off()
		return
	if flow.y < 0.0:
		var ground := body.ground_below(0.35 - flow.y * 0.05)
		if not is_nan(ground):
			_down_the_foot(ground)
			return
	var hit := _wall_under(delta)
	var from_wall := WALL_OFF + _out
	if hit.is_empty():
		# A shop window set back is still the wall; the edge of a roof is not.
		_gap = 0.0 if _is_set_back() else _gap + delta
		if _gap > WALL_GAP:
			# Over the edge, and in over the roof behind it.
			flow -= up * (2.5 if flow.y > 2.0 else 0.0)
			_fall_off()
			return
	else:
		_gap = 0.0
		if hit.normal.y > 0.7:
			_down_the_foot(hit.position.y)
			return
		if hit.normal.y < -0.5:
			if not _goes_round():
				flow *= 0.3
				_fall_off()
				return
			hit = {}
			from_wall = WALL_OFF
		else:
			var turn := Quaternion(up, hit.normal)
			flow = turn * flow
			nose = turn * nose
			up = hit.normal
	_out = move_toward(_out, 0.0, delta * 1.6)
	var off_it: float = minf(from_wall, WALL_OFF + _out) if hit.is_empty() else (body.global_position + Vector3.UP * 0.9 - hit.position).dot(up)
	var met := _slide(flow + up * (WALL_OFF + _out - off_it) * 9.0, delta)
	if met != Vector3.ZERO and met.dot(flow.normalized()) < -0.6 and not _goes_round():
		wobble()
		flow = flow.bounce(met) * 0.3 + up * 2.0
		_fall_off()


## What it hovers over on the wall, felt under the middle and a little ahead: the nearest of the two, so that trim and
## signs count and windows don't. An inside corner ahead counts too.
func _wall_under(delta: float) -> Dictionary:
	var way := flow.normalized()
	var best := {}
	for ahead: float in [0.0, 0.3 + flow.length() * delta * 2.0]:
		var hit := _ray(body.global_position + Vector3.UP * 0.9 + way * ahead, -up * (WALL_OFF + 0.6 + _out))
		if not hit.is_empty() and hit.normal.dot(up) > 0.5 and (best.is_empty() or hit.position.dot(up) > best.position.dot(up)):
			best = hit
	var corner := _ray(body.global_position + Vector3.UP * 0.9, way * (WALL_OFF + 0.1))
	return corner if not corner.is_empty() and corner.normal.dot(way) < -0.5 and not corner.collider is RigidBody3D else best


## Swings out round an awning or a sign, if there is room further out, for a little of its speed. False where it is
## a ceiling.
func _goes_round() -> bool:
	if _out > 0.9:
		return true
	var way := flow.normalized()
	if not _ray(body.global_position + Vector3.UP * 0.9 + up * ROUND_IT, way * 2.6).is_empty() or not _ray(body.global_position + Vector3.UP * 0.9, up * ROUND_IT).is_empty():
		return false
	_out = ROUND_IT
	flow *= 0.92
	return true


## Whether the wall goes on further in, as it does behind a window or a doorway.
func _is_set_back() -> bool:
	return not _ray(body.global_position + Vector3.UP * 0.9, -up * (WALL_OFF + WALL_SET_BACK + _out)).is_empty()


## Out of the wall's foot onto the street: what fell now goes out.
func _down_the_foot(ground: float) -> void:
	var fast := flow.length()
	var level := _level(flow) + _level(up).normalized() * absf(minf(flow.y, 0.0))
	on = On.STREET
	flow = level.normalized() * fast
	nose = flow.normalized() if fast > 0.5 else _level(up).normalized()
	body.global_position.y = ground
	_slope = 0.0


## Off the wall, into the air.
func _fall_off() -> void:
	on = On.AIR
	_spun = 0.0
	_left_ago = 0.0
	nose = _level(flow).normalized() if _level(flow).length() > 0.5 else _level(up).normalized()


# --- The air ---


## Off what it was on, with this much up.
func _leave(rising: float) -> void:
	on = On.AIR
	flow.y = rising
	_spun = 0.0
	_slope = 0.0
	_carved = 0.0


## Falls, spins as the stick says, and finds what it comes down on.
func _fly(stick: Vector2, delta: float) -> void:
	flow.y -= GRAVITY * (2.0 if slamming else (0.45 if burning > 0.0 else 1.0)) * delta
	var level := _level(flow)
	var ahead := level.normalized() if level.length() > 0.5 else nose
	if not slamming:
		flow += ahead.cross(Vector3.UP) * stick.x * AIR_DRIFT * delta
		if level.length() < 4.0 and stick.y > 0.1:
			flow += ahead * AIR_DRIFT * delta
	_turn_in_the_air(stick.x, ahead, delta)
	var before := body.global_position
	var but := _left_rail if _left_ago < SAME_RAIL_AFTER else null
	if not slamming and level.length() > 1.0:
		aim = rails.on_the_way(before, flow, GRAVITY, but)
	_slide(flow + _help(stick.x), delta)
	if on != On.AIR:
		return
	if flow.y <= 0.0:
		var caught := rails.catch_between(before, body.global_position, but) if not slamming else null
		if caught != null:
			_land_on(caught)
			return
		var ground := body.ground_below(0.02)
		if not is_nan(ground):
			body.global_position.y = ground
			_land()
			return
	if not slamming and _left_ago > 0.4:
		_goes_up_a_wall()


## Spins with the stick; without it the nose finds the way it goes by itself.
func _turn_in_the_air(asked: float, ahead: Vector3, delta: float) -> void:
	if absf(asked) > 0.2 and not slamming:
		_spin = move_toward(_spin, -asked * SPIN, SPIN_GAIN * delta)
	else:
		_spin = move_toward(_spin, 0.0, SPIN_GAIN * 1.5 * delta)
		var straight := ahead if nose.dot(ahead) >= 0.0 else -ahead
		var off := nose.signed_angle_to(straight, Vector3.UP)
		nose = nose.rotated(Vector3.UP, off * (1.0 - exp(-3.5 * delta)))
	nose = _level(nose.rotated(Vector3.UP, _spin * delta)).normalized()
	_spun += _spin * delta


## Sideways toward the rail that `aim` found, unless the player steers away from it.
func _help(asked: float) -> Vector3:
	if aim == null:
		return Vector3.ZERO
	var way := heading()
	var right := way.cross(Vector3.UP)
	var off := (aim.rail.at(aim.along) - body.global_position - _level(flow) * aim.seconds).dot(right)
	return Vector3.ZERO if asked * signf(off) < -0.3 else right * clampf(off / maxf(aim.seconds, 0.05), -2.5, 2.5)


## Down. A slam turns what it fell into speed; a spin pays when the nose or the tail comes down first.
func _land() -> void:
	on = On.STREET
	flow = _level(flow)
	_slope = 0.0
	_carved = 0.0
	if slamming:
		slamming = false
		quake = 1.0
		quake_from = maxf(_slam_from - body.global_position.y, 0.0)
		flow += heading() * minf(quake_from * SLAM_PAYS, SLAM_MOST) * (1.0 - clampf(flow.length() / MOST, 0.0, 0.8))
		# Whoever holds the pop through it gets all of the bounce.
		charge = 1.0
	if nose.dot(flow) < 0.0:
		nose = -nose
	var off := nose.angle_to(flow) if flow.length() > 2.0 else 0.0
	if off > STRAIGHT:
		flow *= 1.0 - 0.45 * sin(off)
		if off > SIDEWAYS:
			wobble()
	else:
		_gain(SPIN_PAYS * minf(floorf((absf(_spun) + 0.7) / PI), 3.0))
	_spun = 0.0


# --- Rails ---


## Onto a rail: across it when it came in at a slant, else along.
func _land_on(caught: RailMap.Catch) -> void:
	rail = caught
	on = On.RAIL
	var way := rail.rail.way(rail.along) * rail.heading
	var fast := maxf(_level(flow).length(), RAIL_LEAST)
	flow = way * fast
	nose = _level(way).normalized()
	_beside_rail = body.global_position - rail.rail.at(rail.along)
	_gain(SPIN_PAYS * minf(floorf((absf(_spun) + 0.7) / PI), 3.0))
	_spun = 0.0


## Along the rail, which pulls the board on.
func _grind(stick: Vector2, right: Vector3, pops: bool, delta: float) -> void:
	var line := rail.rail
	var way := line.way(rail.along) * rail.heading
	var fast := maxf(flow.length() - way.y * GRAVITY * 0.65 * delta, RAIL_LEAST)
	if stick.y < -0.3:
		fast = maxf(fast - BRAKE * 0.5 * delta, RAIL_LEAST)
	elif fast < RAIL_TO:
		fast += RAIL_PULLS * delta
	flow = way * fast
	nose = _level(way).normalized()
	rail.along += rail.heading * fast * delta
	var over := not line.has(rail.along)
	if pops or over:
		var aside := nose.cross(Vector3.UP)
		aside *= signf(aside.dot(right)) if absf(aside.dot(right)) > 0.1 else 1.0
		_left_rail = line
		_left_ago = 0.0
		rail = null
		flow = _level(way) * fast + (aside * HOP_ASIDE * stick.x if pops else Vector3.ZERO)
		_leave(way.y * fast + (lerpf(POP_LEAST, POP_MOST, charge) if pops else 1.5))
		return
	if line.closed:
		rail.along = fposmod(rail.along, line.length)
	_beside_rail *= exp(-ONTO_RAIL_RATE * delta)
	body.global_position = line.at(rail.along) + _beside_rail
	body.velocity = flow


# --- All of it ---


## Nearly thrown: no motor and no steering for a moment.
func wobble() -> void:
	wobbling = WOBBLE_SECONDS


## More speed the way it goes, less of it near the most there is.
func _gain(more: float) -> void:
	if flow.length() > 0.5:
		flow += (_level(flow) if on == On.AIR else flow).normalized() * more * (1.0 - clampf(flow.length() / MOST, 0.0, 1.0) * 0.6)


## Moves the body, along what it meets at a slant and off what it meets head-on. The solid thing it met, or zero.
func _slide(wanted: Vector3, delta: float) -> Vector3:
	body.fly_on(wanted, delta)
	var met := Vector3.ZERO
	for i in body.get_slide_collision_count():
		var hit := body.get_slide_collision(i)
		var normal := hit.get_normal()
		if normal.y < -0.5 and flow.y > 0.0 and on == On.AIR:
			flow.y = 0.0
		if hit.get_collider() is RigidBody3D or on != On.WALL and absf(normal.y) > 0.5:
			continue
		met = normal
		if on == On.WALL:
			continue
		var out := _level(normal).normalized()
		var into := -flow.dot(out)
		if into <= 0.0:
			continue
		var straight := into / maxf(_level(flow).length(), 0.01)
		flow += out * into * (1.35 if straight > 0.8 else 1.0)
		if straight > 0.8 and into > 7.0:
			wobble()
	return met


## The nearest solid thing that way from this high up the body, or nothing.
func _feel(way: Vector3, reach: float, high: float) -> Dictionary:
	return _ray(body.global_position + Vector3.UP * high, way.normalized() * reach)


## A ray along `reach`.
func _ray(from: Vector3, reach: Vector3) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(from, from + reach, 1, [body.get_rid()])
	return body.get_world_3d().direct_space_state.intersect_ray(ray)


## Without its height.
static func _level(way: Vector3) -> Vector3:
	return Vector3(way.x, 0.0, way.z)
