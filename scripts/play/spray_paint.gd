class_name SprayPaint
extends Node3D
## Paint on the city's walls. Owns: the mark, its colours, and how a stamp is written down as a change of the
## shared world (`WorldChanges`): where, facing which way, what colour. Every machine draws the same mark from that.

const REACH := 2.6  ## metres from the eyes to the wall
const CHEST := 1.25  ## metres over the ground, for a wall in passing
const SIZE := 1.3  ## metres across
const FRESH_M := 4.0  ## a spot with no other stamp this near is a fresh one
const DEPTH := 0.3  ## how far into and out of the wall it reaches, over trim and window frames
const MOST := 150  ## stamps in one world; the host takes the oldest off for the next one
const COLOURS: Array[Color] = [Color(0.95, 0.1, 0.45), Color(0.05, 0.85, 0.9), Color(1.0, 0.75, 0.05),
	Color(0.45, 0.95, 0.15), Color(0.6, 0.25, 0.95), Color(0.98, 0.98, 0.95)]
const PIXELS := 160  ## along each side of the mark's picture

const _KIND := 1  ## first byte of a stamp, for whatever else gets `WorldChanges.new_key` keys one day

var _changes: WorldChanges
var _world: OpenWorld
var _mark: ImageTexture
var _stamps: Dictionary[int, Decal] = {}


## Shows the stamps of `changes`, which belong to `world`.
func _init(world: OpenWorld, changes: WorldChanges) -> void:
	_world = world
	_changes = changes


## Listens while it is there, and draws the mark once.
func _enter_tree() -> void:
	EventBus.subscribe(WorldChanged, _on_changed)
	if _mark == null:
		_mark = ImageTexture.create_from_image(draw_mark(PIXELS))


## Stops listening.
func _exit_tree() -> void:
	EventBus.unsubscribe(WorldChanged, _on_changed)


## Stamps the wall that `walker` stands before and looks at. False where there is none.
func spray(walker: ThirdPersonWalker, colour: int) -> bool:
	var eyes := walker.global_position + Vector3.UP * walker.eye_height()
	var look := eyes - walker.camera.global_basis.z * REACH
	var ray := PhysicsRayQueryParameters3D.create(eyes, look, 1, [walker.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return _stamp(hit, colour)


## Stamps the nearest wall to either side of somebody who goes past it `heading` that way, without them looking at it.
## Where it is, or `Vector3.INF` where there is none in reach.
func spray_passing(walker: ThirdPersonWalker, heading: Vector3, colour: int) -> Vector3:
	var chest := walker.global_position + Vector3.UP * CHEST
	var aside := heading.cross(Vector3.UP).normalized()
	var best := {}
	for way: Vector3 in [aside, -aside, aside + heading * 0.6, heading * 0.6 - aside, heading]:
		var ray := PhysicsRayQueryParameters3D.create(chest, chest + way.normalized() * REACH, 1, [walker.get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty() and (best.is_empty() or chest.distance_to(hit.position) < chest.distance_to(best.position)):
			best = hit
	return best.position if _stamp(best, colour) else Vector3.INF


## Whether none of `among`, as `stamps` has them, is near that place.
static func is_fresh(place: Vector3, among: Array) -> bool:
	return among.all(func(stamp: Array) -> bool: return place.distance_to(stamp[0]) > FRESH_M)


## Puts the mark where a ray met a wall. False when it met none.
func _stamp(hit: Dictionary, colour: int) -> bool:
	if hit.is_empty() or not hit.collider is StaticBody3D or hit.collider is AnimatableBody3D or absf(hit.normal.y) > 0.5:
		return false
	var data := NetWriter.new().u8(_KIND).vector3(hit.position).vector3(hit.normal).u8(posmod(colour, COLOURS.size())).bytes()
	_changes.set_value(WorldChanges.new_key(), data)
	EventBus.emit(WorldInteraction.new(WorldInteraction.SPRAY, hit.collider, hit.position))
	return true


## Every stamp, by its key: [place, the way the wall faces, colour].
func stamps() -> Dictionary[int, Array]:
	var out: Dictionary[int, Array] = {}
	for key in _changes.keys():
		var stamp := read(_changes.value(key))
		if not stamp.is_empty():
			out[key] = stamp
	return out


## Whether this stamp is still on its wall.
func has(key: int) -> bool:
	return _stamps.has(key)


## A stamp's [place, the way the wall faces, colour], or nothing when the bytes are no stamp.
static func read(data: PackedByteArray) -> Array:
	var from := NetReader.new(data)
	var kind := from.u8()
	var place := from.vector3()
	var normal := from.vector3()
	var colour := from.u8()
	if not from.ok or from.left() > 0 or kind != _KIND or absf(normal.length() - 1.0) > 0.01 \
			or absf(normal.y) > 0.6 or colour >= COLOURS.size():
		return []
	return [place, normal, colour]


## A stamp came, or one was taken off.
func _on_changed(event: WorldChanged) -> void:
	if event.changes != _changes:
		return
	if _stamps.has(event.key):
		_stamps[event.key].queue_free()
		_stamps.erase(event.key)
	var stamp := read(event.data)
	if stamp.is_empty():
		return
	_stamps[event.key] = _show(stamp[0], stamp[1], COLOURS[stamp[2]])
	if _stamps.size() > MOST and _world.session.is_host():
		_changes.erase(stamps().keys()[0])


## The mark on the wall. A decal looks down its -Y, with its picture's top at -Z.
func _show(place: Vector3, normal: Vector3, colour: Color) -> Decal:
	var up := (Vector3.UP - normal * normal.y).normalized()
	var decal := Decal.new()
	decal.texture_albedo = _mark
	decal.modulate = colour
	decal.size = Vector3(SIZE, DEPTH, SIZE)
	decal.normal_fade = 0.4
	decal.cull_mask = 1
	decal.transform = Transform3D(Basis(normal.cross(-up), normal, -up), place)
	add_child(decal)
	return decal


## The mark, white on nothing: a thick ring open at the top right, an arrow shooting out of it, and paint that ran.
static func draw_mark(pixels: int) -> Image:
	var image := Image.create(pixels, pixels, false, Image.FORMAT_RGBA8)
	var random := RandomNumberGenerator.new()
	random.seed = 7
	for y in pixels:
		for x in pixels:
			# -1 to 1 across the picture, y downward
			var at := Vector2(x + 0.5, y + 0.5) / pixels * 2.0 - Vector2.ONE
			var away := _from_mark(at)
			# solid inside the line, a soft edge, then loose droplets
			var paint := 1.0 - smoothstep(-0.015, 0.03, away)
			if random.randf() < 0.3 * exp(-maxf(away, 0.0) * 14.0):
				paint = maxf(paint, random.randf_range(0.2, 0.8))
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, paint * 0.95 if at.length() < 0.99 else 0.0))
	image.generate_mipmaps()
	return image


## How far a point is outside the painted lines; below 0 is inside.
static func _from_mark(at: Vector2) -> float:
	var ring := absf(at.distance_to(Vector2(-0.12, 0.05)) - 0.46) - 0.085
	var gap := 0.3 - at.distance_to(Vector2(0.24, -0.3))
	var nearest := maxf(ring, gap)
	for line: Array in [
		[Vector2(-0.16, 0.12), Vector2(0.62, -0.62), 0.075],  # the arrow
		[Vector2(0.3, -0.68), Vector2(0.66, -0.66), 0.07], [Vector2(0.68, -0.3), Vector2(0.66, -0.66), 0.07],  # its head
		[Vector2(-0.38, 0.42), Vector2(-0.38, 0.86), 0.022], [Vector2(-0.05, 0.5), Vector2(-0.05, 0.72), 0.026],  # drips
		[Vector2(0.17, 0.42), Vector2(0.17, 0.62), 0.018],
	]:
		var closest := Geometry2D.get_closest_point_to_segment(at, line[0], line[1])
		nearest = minf(nearest, at.distance_to(closest) - line[2])
	return nearest
