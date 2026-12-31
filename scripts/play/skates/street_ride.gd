@abstract class_name StreetRide
extends TraversalMove
## What the street skates and the hoverboard have in common: put on with a key and kept on, until it is pressed again
## or the other one is put on. Owns: that, the view that turns along, the ring on the rail ahead and the tag in passing.

## The view turns along at this rate (1/s), from this long after the player last turned it.
const VIEW_RATE := 1.5
const VIEW_AFTER := 1.1
const VIEW_FROM := 4.0
## On a rail it looks at the rail this many metres ahead, and faster, or it would hang back in a bend.
const VIEW_AHEAD := 8.0
const VIEW_RATE_ON_RAIL := 4.0
const TAG_SECONDS := 0.45

## Whether it is on the feet, also while another move has the body.
var worn := false

var _tag_left := 0.0
var _view_was := 0.0
var _view_free := 0.0
var _ring: MeshInstance3D


## On and off.
func pressed() -> void:
	worn = not worn
	if worn:
		for other in traversal.moves():
			if other is StreetRide and other != self:
				(other as StreetRide).worn = false
		if traversal.current == null or traversal.current is StreetRide:
			traversal.start(id)
	elif traversal.current == self:
		if is_down():
			traversal.stop()
			walker.grounded = true
		else:
			let_go()


## Whenever the feet have the body, for as long as they are worn.
func takes_over() -> bool:
	return worn and not walker.ledges.is_on()


## The ring goes away with it.
func end() -> void:
	show_aim(null)


## Whether it is on the street, where taking it off leaves somebody standing.
@abstract func is_down() -> bool


## The way it goes, level.
@abstract func way() -> Vector3


## A tag was put on a wall; `fresh` where there was none near.
@abstract func tagged(fresh: bool) -> void


## The trick key went down while it is in use.
@abstract func trick() -> void


## Tags the wall it goes past. A fresh spot fills a can. False where there is no wall.
func spray(paint: SprayPaint, colour: int) -> bool:
	var stamps := paint.stamps().values()
	var place := paint.spray_passing(walker as ThirdPersonWalker, way(), colour)
	if place == Vector3.INF:
		return false
	tagged(SprayPaint.is_fresh(place, stamps))
	state.anchor = place
	_tag_left = TAG_SECONDS
	return true


## Lets the hand go of a tag after a moment.
func keep_tagging(delta: float) -> void:
	_tag_left -= delta
	if _tag_left <= 0.0:
		state.anchor = walker.global_position


## Turns the view along from the way it looks now.
func see_from_here() -> void:
	_view_was = walker.view_yaw()


## Turns the view along with the way it goes, unless the player looks somewhere else.
func turn_view(heading: Vector3, speed: float, rail: RailMap.Catch, delta: float, rate := VIEW_RATE, most := deg_to_rad(130.0)) -> void:
	if absf(angle_difference(_view_was, walker.view_yaw())) > 0.0005:
		_view_free = VIEW_AFTER
	_view_free -= delta
	if _view_free <= 0.0 and speed > VIEW_FROM:
		var ahead := heading
		if rail != null:
			var there := rail.rail.at(rail.along + rail.heading * VIEW_AHEAD) - walker.global_position
			if Vector2(there.x, there.z).length() > 2.0:
				ahead = there
			rate = VIEW_RATE_ON_RAIL
		var goal := atan2(-ahead.x, -ahead.z)
		var off := angle_difference(walker.view_yaw(), goal)
		# Coming at the camera it stays, or it would spin round.
		if absf(off) < most:
			walker.turn_view(Vector2(-off * (1.0 - exp(-rate * delta)), 0.0))
	_view_was = walker.view_yaw()


## A ring round the rail that it is about to land on. Only the player sees it.
func show_aim(aim: RailMap.Catch) -> void:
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
	var runs := aim.rail.way(aim.along)
	_ring.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, runs)), aim.rail.at(aim.along))
