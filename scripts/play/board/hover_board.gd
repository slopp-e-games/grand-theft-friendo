class_name HoverBoard
extends StreetRide
## The hoverboard, as one of the ways to get about. Owns: the keys, how the body goes with it, and what others see.
## How it moves is `BoardMotion`'s; what it is for and how it differs from the skates is in docs/hoverboard.md.

## What `state.flags` says: the lowest two bits are `BoardMotion.On`, the next three what else it does.
const DOING := 2
const BURNING := 32
enum Doing { NOTHING, CHARGE, SLAM, QUAKE, WOBBLE, BRAKE }

const LEAN_MOST := deg_to_rad(30.0)
## A slam's shock: how far it reaches for each metre it came down, at least and at most, and how hard it kicks.
const SHOCK_FROM := 1.0
const SHOCK_LEAST := 2.5
const SHOCK_MOST := 6.0
const SHOCK_KICK := 5.0
## The view comes round faster than on skates: here A and D steer, not the way the view points.
const TURN_VIEW_RATE := 2.8

var motion: BoardMotion

var _was_on := -1
var _fast_was := false
var _had_quake := false


## Its name, number and key.
func _init() -> void:
	id = &"board"
	number = 14
	shown = "Hoverboard, on and off"
	keys = [InputMappingBuilder.key(KEY_B), InputMappingBuilder.pad_button(JOY_BUTTON_DPAD_DOWN)]
	uses_up = true
	poses_file = "res://scripts/play/board/board_moves.json"


## Whenever the feet have the body, for as long as it is put on.
func takes_over() -> bool:
	return worn and not walker.ledges.is_on()


## Goes on with the speed the body has.
func begin() -> void:
	if motion == null:
		motion = BoardMotion.new(walker, RailLine.here)
	motion.start(walker.velocity, upright(Vector3.ZERO) * Vector3.FORWARD, not is_nan(walker.ground_below(0.1)))
	see_from_here()
	_fast_was = wish().fast


## On the street, where taking it off leaves somebody standing.
func is_down() -> bool:
	return motion.on == BoardMotion.On.STREET


## The way it goes, for a tag in passing.
func way() -> Vector3:
	return motion.heading()


## A tag was put on a wall.
func tagged(fresh: bool) -> void:
	motion.tagged(fresh)


## Down, hard.
func trick() -> void:
	if traversal.current == self:
		motion.slam()


## One physics step.
func step(delta: float) -> void:
	var asked := wish()
	if asked.fast and not _fast_was:
		motion.burn()
	_fast_was = asked.fast
	motion.step(asked.stick, asked.up, Vector3.RIGHT.rotated(Vector3.UP, walker.view_yaw()), delta)
	walker.velocity = motion.velocity()
	walker.grounded = motion.on == BoardMotion.On.STREET
	if motion.quake > 0.0 and not _had_quake:
		_shake()
	_had_quake = motion.quake > 0.0
	_tell(delta)
	_turn(delta)
	# Up a wall and back it comes at the camera, which then has to come round.
	var level := Vector2(motion.flow.x, motion.flow.z).length()
	turn_view(motion.heading(), level if motion.on != BoardMotion.On.WALL or level > motion.speed() * 0.5 else 0.0, motion.rail, delta, TURN_VIEW_RATE, PI)
	show_aim(motion.aim)
	if motion.on != _was_on:
		if motion.on != BoardMotion.On.AIR:
			EventBus.emit(WorldInteraction.new(WorldInteraction.STEP, walker, walker.global_position, 1.0))
		_was_on = motion.on


## Opens the view with the speed, and at once for a can that burns or a slam.
func rush() -> float:
	return 0.5 * smoothstep(9.0, BoardMotion.MOST, motion.speed()) + (0.4 if motion.burning > 0.0 else 0.4 * motion.quake)


## Writes down what others need to see.
func _tell(delta: float) -> void:
	var doing := Doing.NOTHING
	state.phase = motion.run.cans / float(SkateRun.MOST_CANS)
	if motion.wobbling > 0.0:
		doing = Doing.WOBBLE
	elif motion.slamming:
		doing = Doing.SLAM
	elif motion.quake > 0.0 and motion.quake_from > SHOCK_FROM:
		doing = Doing.QUAKE
		state.phase = 1.0 - motion.quake
	elif motion.charging:
		doing = Doing.CHARGE
		state.phase = motion.charge
	elif motion.braking and motion.speed() > 1.0:
		doing = Doing.BRAKE
	state.flags = int(motion.on) | int(doing) << DOING | (BURNING if motion.burning > 0.0 else 0)
	keep_tagging(delta)


## Goes with the board: along the nose, up out of what it hovers over, into the turn.
func _turn(delta: float) -> void:
	var up := motion.up
	var nose := (motion.nose - up * motion.nose.dot(up)).normalized()
	var flat := Basis(nose.cross(up), up, -nose).orthonormalized().get_rotation_quaternion()
	var steep := asin(clampf(motion.velocity().normalized().y, -1.0, 1.0)) * 0.7 if motion.on == BoardMotion.On.RAIL or is_down() else 0.0
	var share := 1.0 if motion.on != BoardMotion.On.AIR else 0.4
	turn_toward(flat * Quaternion(Vector3.RIGHT, steep) * Quaternion(Vector3.BACK, -motion.lean * LEAN_MOST * share), 14.0, delta)


## Kicks every loose thing around away and up, the harder the higher the slam came from.
func _shake() -> void:
	if motion.quake_from < SHOCK_FROM:
		return
	var reach := clampf(motion.quake_from * 1.2, SHOCK_LEAST, SHOCK_MOST)
	var ball := SphereShape3D.new()
	ball.radius = reach
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.transform.origin = walker.global_position + Vector3.UP * 0.5
	query.exclude = [walker.get_rid()]
	for hit in walker.get_world_3d().direct_space_state.intersect_shape(query):
		var loose := hit.collider as RigidBody3D
		if loose == null or loose.freeze:
			continue
		var out := level(loose.global_position - walker.global_position)
		var near := 1.0 - 0.6 * clampf(out.length() / reach, 0.0, 1.0)
		loose.apply_impulse((out.normalized() + Vector3.UP * 0.7) * minf(loose.mass * SHOCK_KICK * near, Kick.STRONGEST), Vector3.UP * Kick.HIGH)
		EventBus.emit(WorldInteraction.new(WorldInteraction.HIT, loose, loose.global_position, 1.0, walker))


## Its board, made before it is needed.
func gear() -> Dictionary[StringName, Callable]:
	return {&"board": BoardGear.new}


## Holds a figure on its board, from what `_tell` wrote.
func show(look: TraversalLook, now: TraversalState, _delta: float) -> void:
	var on := (now.flags & 3) as BoardMotion.On
	var doing := (now.flags >> DOING & 7) as Doing
	look.off_the_feet()
	look.sink(-BoardGear.LIFT)
	var board := look.gear(&"board") as BoardGear
	board.ride(on, doing, now.phase, now.is_flagged(BURNING), now.velocity)
	match doing:
		Doing.CHARGE:
			look.act(&"board_ride", 1.0 - now.phase)
			look.act(&"board_low", now.phase)
		Doing.SLAM:
			look.act(&"board_slam")
		Doing.QUAKE:
			look.act(&"board_low", 1.0 - now.phase)
			look.act(&"board_ride", now.phase)
		Doing.WOBBLE:
			look.act(&"board_wobble")
		Doing.BRAKE:
			look.act(&"board_brake")
		_:
			if on == BoardMotion.On.AIR:
				var high := smoothstep(5.0, 0.0, absf(now.velocity.y))
				look.act(&"board_air", 1.0 - high)
				look.act(&"board_grab", high)
			elif on == BoardMotion.On.WALL:
				look.act(&"board_wall")
			else:
				var fast := smoothstep(11.0, 16.0, now.velocity.length())
				look.act(&"board_ride", 1.0 - fast)
				look.act(&"board_fast", fast)
	if now.anchor.distance_to(look.figure.global_position) > 0.5:
		var beside := look.figure.global_basis.x.dot(now.anchor - look.figure.global_position)
		look.hold(1 if beside > 0.0 else 0, now.anchor)
