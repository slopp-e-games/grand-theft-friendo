class_name StreetSkates
extends TraversalMove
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
## The view turns along at this rate (1/s), from this long after the player last turned it.
const VIEW_RATE := 1.5
const VIEW_AFTER := 1.1
const VIEW_FROM := 4.0
## On a rail it looks at the rail this many metres ahead, and faster, or it would hang back in a bend.
const VIEW_AHEAD := 8.0
const VIEW_RATE_ON_RAIL := 4.0
const TAG_SECONDS := 0.45

## Whether they are on the feet, also while another move has the body.
var worn := false
var motion: SkateMotion

var _jump_was := false
var _fast_was := false
var _grind_left := false
var _was_on := -1
var _tag_left := 0.0
var _view_was := 0.0
var _view_free := 0.0
var _ring: MeshInstance3D


## Its name, number and key.
func _init() -> void:
	id = &"skates"
	number = 12
	shown = "Street skates, on and off"
	keys = [InputMappingBuilder.key(KEY_Z), InputMappingBuilder.pad_button(JOY_BUTTON_DPAD_LEFT)]
	uses_up = true
	poses_file = POSES


## On and off.
func pressed() -> void:
	worn = not worn
	if worn:
		if traversal.current == null:
			traversal.start(id)
	elif traversal.current == self:
		if motion.on == SkateMotion.On.STREET:
			traversal.stop()
			walker.grounded = true
		else:
			let_go()


## Whenever the feet have the body, for as long as they are worn.
func takes_over() -> bool:
	return worn and not walker.ledges.is_on()


## Goes on with the speed the body has.
func begin() -> void:
	if motion == null:
		motion = SkateMotion.new(walker, RailLine.here)
	motion.start(walker.velocity, upright(Vector3.ZERO) * Vector3.FORWARD, not is_nan(walker.ground_below(0.1)))
	_view_was = walker.view_yaw()
	_jump_was = wish().up
	_fast_was = wish().fast


## The ring goes away with them.
func end() -> void:
	if _ring != null:
		_ring.visible = false


## A trick, by the way the stick points.
func trick() -> void:
	if traversal.current == self:
		motion.do_trick(wish().stick)


## Tags the wall it goes past. A fresh spot fills a can. False where there is no wall.
func spray(paint: SprayPaint, colour: int) -> bool:
	var stamps := paint.stamps().values()
	var place := paint.spray_passing(walker as ThirdPersonWalker, motion.heading, colour)
	if place == Vector3.INF:
		return false
	motion.tagged(SprayPaint.is_fresh(place, stamps))
	state.anchor = place
	_tag_left = TAG_SECONDS
	return true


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
	_turn_view(delta)
	_show_aim()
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
	_tag_left -= delta
	if _tag_left <= 0.0:
		state.anchor = walker.global_position


## Faces the way it goes, leans into turns and off walls, and goes along with slopes.
func _turn(delta: float) -> void:
	var way := motion.velocity().normalized()
	var steep := asin(clampf(way.y, -1.0, 1.0)) if motion.on == SkateMotion.On.RAIL or motion.on == SkateMotion.On.STREET else 0.0
	var lean := clampf(atan(motion.speed * motion.turning / 14.0), -LEAN_MOST, LEAN_MOST)
	if motion.on == SkateMotion.On.WALL:
		lean = -WALL_LEAN if state.is_flagged(LEFT) else WALL_LEAN
	turn_toward(upright(motion.heading) * Quaternion(Vector3.RIGHT, steep * SLOPE_SHARE) * Quaternion(Vector3.BACK, lean), 11.0, delta)


## Turns the view along with the way it goes, unless the player looks somewhere else.
func _turn_view(delta: float) -> void:
	if absf(angle_difference(_view_was, walker.view_yaw())) > 0.0005:
		_view_free = VIEW_AFTER
	_view_free -= delta
	if _view_free <= 0.0 and motion.speed > VIEW_FROM:
		var ahead := motion.heading
		var rate := VIEW_RATE
		if motion.on == SkateMotion.On.RAIL:
			var there := motion.rail.rail.at(motion.rail.along + motion.rail.heading * VIEW_AHEAD) - walker.global_position
			if Vector2(there.x, there.z).length() > 2.0:
				ahead = there
			rate = VIEW_RATE_ON_RAIL
		var goal := atan2(-ahead.x, -ahead.z)
		var off := angle_difference(walker.view_yaw(), goal)
		# Coming at the camera it stays, or it would spin round.
		if absf(off) < deg_to_rad(130.0):
			walker.turn_view(Vector2(-off * (1.0 - exp(-rate * delta)), 0.0))
	_view_was = walker.view_yaw()


## A ring round the rail that it is about to land on. Only the player sees it.
func _show_aim() -> void:
	var aim := motion.aim
	if aim == null:
		if _ring != null:
			_ring.visible = false
		return
	if _ring == null:
		_ring = MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = 0.3
		ring.outer_radius = 0.36
		ring.rings = 32
		ring.ring_segments = 8
		_ring.mesh = ring
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.albedo_color = Color(1.0, 1.0, 1.0, 0.85)
		glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ring.material_override = glow
		_ring.top_level = true
		_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		walker.add_child(_ring)
	_ring.visible = true
	# A torus lies flat, its hole along up: up goes along the rail.
	var way := aim.rail.way(aim.along)
	_ring.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, way)), aim.rail.at(aim.along))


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
