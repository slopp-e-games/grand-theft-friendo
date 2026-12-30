extends SceneTree
## Compares what is drawn of the Decks' buildings with what is solid, by rays from above and from the sides:
##
##   godot --headless --fixed-fps 60 --script res://tools/decks/test_solid.gd -- online=false
##
## A place counts as wrong when one would sink into a roof, or go through a wall, by more than `OFF`. Ends with code 0
## when none is.

const OFF := 0.25  ## metres
const REACH := 420.0  ## metres around the middle, as far as anybody flies
const DOWN := 40000  ## rays
const ASIDE := 12000
const DRAWN := 1 << 19  ## the physics layer that what is drawn is put on
const BIG := [&"facade", &"concrete", &"wet"]  ## what buildings are made of

var _place: Node3D
var _random := RandomNumberGenerator.new()
var _wrong := 0


## Starts the block.
func _initialize() -> void:
	_random.seed = 7
	_place = (load("res://scenes/decks.tscn") as PackedScene).instantiate()
	root.add_child(_place)
	_place.finished.connect(_begin, CONNECT_DEFERRED)


## Makes every wall that is drawn solid a second time, on a layer of its own, then sends the rays.
func _begin() -> void:
	for mesh: MeshInstance3D in _place.find_children("*", "MeshInstance3D", false, false):
		if not BIG.any(func(material: StringName) -> bool: return mesh.name.begins_with(material)):
			continue
		var body := StaticBody3D.new()
		var holder := CollisionShape3D.new()
		holder.shape = mesh.mesh.create_trimesh_shape()
		body.collision_layer = DRAWN
		body.add_child(holder)
		_place.add_child(body)
	await physics_frame
	await physics_frame
	var above := _send("from above", DOWN, func() -> Array:
		var at := Vector3(_random.randf_range(-REACH, REACH), 420.0, _random.randf_range(-REACH, REACH))
		return [at, at + Vector3.DOWN * 430.0])
	var beside := _send("from the side", ASIDE, func() -> Array:
		var way := Vector3.FORWARD.rotated(Vector3.UP, _random.randf() * TAU)
		var at := Vector3(_random.randf_range(-60, 60), _random.randf_range(DecksPlan.FAST + 6.0, 200.0), _random.randf_range(-60, 60))
		return [at, at + way * REACH])
	print("%d of %d rays from above and %d of %d from the side are wrong" % [above, DOWN, beside, ASIDE])  # 0 of 40000 rays from above and 0 of 12000 from the side are wrong
	quit(1 if above + beside > 0 else 0)


## Sends rays and counts those that get further into what is drawn than they should. Tells of the first few.
func _send(what: String, count: int, pick: Callable) -> int:
	var space := root.world_3d.direct_space_state
	var wrong := 0
	for i in count:
		var ends: Array = pick.call()
		var drawn := space.intersect_ray(PhysicsRayQueryParameters3D.create(ends[0], ends[1], DRAWN))
		if drawn.is_empty():
			continue
		var solid := space.intersect_ray(PhysicsRayQueryParameters3D.create(ends[0], ends[1], 1))
		var into: float = (ends[1] if solid.is_empty() else solid.position).distance_to(ends[0]) - drawn.position.distance_to(ends[0])
		if into <= OFF:
			continue
		wrong += 1
		if wrong <= 12:
			print("  %s, at %s one gets %.1f m into what is drawn" % [what, (drawn.position as Vector3).snappedf(0.1), into])  #   from above, at (30.2, 81.0, -4.0) one gets 1.1 m into what is drawn
	return wrong
