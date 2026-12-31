class_name StreetSkates
extends StreetRide
## Street skates, as one of the ways to get about: once they are on, the street, rails and walls are skated, and any
## other move can take over in the air and hand back on the ground. Owns: the keys, the poses, the view that turns
## along, and what others see. How it moves is `SkateMotion`'s; the design is in docs/street-skates.md.

const POSES := "res://scripts/play/skates/skate_moves.json"
## What `state.flags` says: the lowest two bits are `SkateMotion.On`, the next three the trick or what else it does.
const DOING := 2
const PUSHING := 32
const LEFT := 64
enum Doing { NOTHING, GRAB, SPIN_LEFT, SPIN_RIGHT, FRONT_FLIP, BACK_FLIP, STUMBLE, BRAKE }
const TRICKS: Array[StringName] = [&"", &"grab", &"spin_left", &"spin_right", &"front_flip", &"back_flip"]

## Radians: into a turn, off a wall, and how much of a slope the body goes along with.
const LEAN_MOST := deg_to_rad(34.0)
const WALL_LEAN := deg_to_rad(26.0)
const SLOPE_SHARE := 0.6
var motion: SkateMotion

var _jump_was := false
var _fast_was := false
var _grind_left := false
var _was_on := -1


## Its name, number and key.
func _init() -> void:
	id = &"skates"
	number = 12
	shown = "Street skates, on and off"
	keys = [InputMappingBuilder.key(KEY_Z), InputMappingBuilder.pad_button(JOY_BUTTON_DPAD_LEFT)]
	uses_up = true
	poses_file = POSES


## Goes on with the speed the body has.
func begin() -> void:
	if motion == null:
		motion = SkateMotion.new(walker, RailLine.here)
	motion.start(walker.velocity, upright(Vector3.ZERO) * Vector3.FORWARD, not is_nan(walker.ground_below(0.1)))
	see_from_here()
	_jump_was = wish().up
	_fast_was = wish().fast


## On the street, where taking them off leaves somebody standing.
func is_down() -> bool:
	return motion.on == SkateMotion.On.STREET


## The way it goes, for a tag in passing.
func way() -> Vector3:
	return motion.heading


## A tag was put on a wall.
func tagged(fresh: bool) -> void:
	motion.tagged(fresh)


## A trick, by the way the stick points.
func trick() -> void:
	if traversal.current == self:
		motion.do_trick(wish().stick)


## One physics step.
func step(delta: float) -> void:
	var asked := wish()
	if asked.up and not _jump_was:
		motion.jump()
	if asked.fast and not _fast_was:
		motion.boost()
	_jump_was = asked.up
	_fast_was = asked.fast
	motion.step(asked.direction, delta)
	walker.velocity = motion.velocity()
	walker.grounded = motion.on == SkateMotion.On.STREET
	_tell(delta)
	_turn(delta)
	turn_view(motion.heading, motion.speed, motion.rail, delta)
	show_aim(motion.aim)
	if motion.on != _was_on:
		_be_heard()
		_was_on = motion.on


## Opens the view with the speed, and at once for a boost.
func rush() -> float:
	return 0.5 * smoothstep(9.0, SkateRun.MOST, motion.speed) + 0.4 * motion.boosting


## Writes down what others need to see.
func _tell(delta: float) -> void:
	if motion.on != _was_on and motion.on == SkateMotion.On.RAIL:
		_grind_left = randf() < 0.5
	var doing := Doing.NOTHING
	if motion.stumbling > 0.0:
		doing = Doing.STUMBLE
	elif motion.trick != null:
		doing = TRICKS.find(motion.trick.id) as Doing
	elif motion.on == SkateMotion.On.STREET and motion.speed > 1.5 and motion.heading.dot(wish().direction) < -0.5:
		doing = Doing.BRAKE
	var left := _grind_left
	if motion.on == SkateMotion.On.WALL:
		left = motion.wall_normal.dot(motion.heading.cross(Vector3.UP)) > 0.0
	var pushing := wish().direction.length() > 0.1 and motion.speed < SkateMotion.PUSH_TO + 0.5
	state.flags = int(motion.on) | int(doing) << DOING | (PUSHING if pushing else 0) | (LEFT if left else 0)
	# The cans, while no trick needs it.
	state.phase = motion.trick_done if motion.trick != null else motion.run.cans / float(SkateRun.MOST_CANS)
	keep_tagging(delta)


## Faces the way it goes, leans into turns and off walls, and goes along with slopes.
func _turn(delta: float) -> void:
	var way := motion.velocity().normalized()
	var steep := asin(clampf(way.y, -1.0, 1.0)) if motion.on == SkateMotion.On.RAIL or motion.on == SkateMotion.On.STREET else 0.0
	var lean := clampf(atan(motion.speed * motion.turning / 14.0), -LEAN_MOST, LEAN_MOST)
	if motion.on == SkateMotion.On.WALL:
		lean = -WALL_LEAN if state.is_flagged(LEFT) else WALL_LEAN
	turn_toward(upright(motion.heading) * Quaternion(Vector3.RIGHT, steep * SLOPE_SHARE) * Quaternion(Vector3.BACK, lean), 11.0, delta)


## Raises what sounds hang on: feet coming down on a street, a rail or a wall.
func _be_heard() -> void:
	if motion.on != SkateMotion.On.AIR:
		EventBus.emit(WorldInteraction.new(WorldInteraction.STEP, walker, walker.global_position, 1.0))


## Holds a figure on its skates, from what `_tell` wrote.
func show(look: TraversalLook, now: TraversalState, delta: float) -> void:
	var on := (now.flags & 3) as SkateMotion.On
	var doing := (now.flags >> DOING & 7) as Doing
	var speed := now.velocity.length()
	look.off_the_feet()
	look.sink(-SkateGear.LIFT)
	var gear := look.gear(&"skates", SkateGear.new) as SkateGear
	gear.roll(speed * delta, on == SkateMotion.On.RAIL)
	if doing == Doing.NOTHING:
		gear.show_cans(roundi(now.phase * SkateRun.MOST_CANS))
	_pose(look, now, on, doing, speed)
	if now.anchor.distance_to(look.figure.global_position) > 0.5:
		var beside := look.figure.global_basis.x.dot(now.anchor - look.figure.global_position)
		look.hold(1 if beside > 0.0 else 0, now.anchor)


## The pose for what it is on and what it does there.
func _pose(look: TraversalLook, now: TraversalState, on: SkateMotion.On, doing: Doing, speed: float) -> void:
	if doing == Doing.STUMBLE:
		look.act(&"skate_stumble")
	elif doing == Doing.BRAKE:
		look.act(&"skate_brake")
	elif doing != Doing.NOTHING:
		var trick := SkateTricks.named(TRICKS[doing])
		var done := lerpf(now.phase, smoothstep(0.0, 1.0, now.phase), 0.5)
		look.act(&"skate_grab" if trick.turns == Vector3.ZERO else (&"skate_spin" if trick.turns.x != 0.0 else &"skate_ball"))
		look.figure.attitude = now.attitude * Quaternion(Vector3.UP, TAU * trick.turns.x * done) \
				* Quaternion(Vector3.RIGHT, -TAU * trick.turns.y * done)
	elif on == SkateMotion.On.AIR:
		look.act(&"skate_air")
	elif on == SkateMotion.On.RAIL:
		look.act(&"skate_grind" if now.is_flagged(LEFT) else &"skate_grind_low")
	elif on == SkateMotion.On.WALL:
		look.act(&"skate_wall_left" if now.is_flagged(LEFT) else &"skate_wall_right")
	else:
		var fast := smoothstep(11.0, 14.5, speed)
		var push := 1.0 - fast if now.is_flagged(PUSHING) else 0.0
		look.act(&"skate_fast", fast)
		look.act(&"skate_push", push)
		look.act(&"skate_glide", 1.0 - fast - push)
