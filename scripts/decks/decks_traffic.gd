class_name DecksTraffic
extends Node3D
## The Decks' cars: a jam in the old street that crawls one place at a time, steady traffic on the deck, fast traffic
## above. Owns: the lanes, how many cars each has and which. How they move is `LaneFlow`'s. The jam's cars are solid;
## the others go through whoever stands in their way, as in the first city.

const JAM_GAP := 1.7  ## metres from bumper to bumper, at least
const DECK_SPEED := 9.0
const FAST_SPEED := 30.0
const LAMP := 0.8

var lanes: Array[LaneFlow] = []

var _random := RandomNumberGenerator.new()
var _scenes := {}
var _materials: DecksMaterials


## Every lane with its cars.
func build(materials: DecksMaterials, seed_value: int) -> void:
	_materials = materials
	_random.seed = seed_value
	_scenes = TrafficCars.load_scenes()
	var south := DecksPlan.OLD_SOUTH + DecksPlan.TUNNEL - 3.0
	var far := DecksPlan.CROSS_END + DecksPlan.TUNNEL - 3.0
	var cross := (DecksPlan.CROSS.x + DecksPlan.CROSS.y) / 2.0
	_jam([Vector3(1.95, 0, south), Vector3(1.95, 0, cross + 1.95), Vector3(far, 0, cross + 1.95)])
	_jam([Vector3(-far, 0, cross + 1.95), Vector3(-1.95, 0, cross + 1.95), Vector3(-1.95, 0, south)])
	_jam([Vector3(far, 0, cross - 1.95), Vector3(-far, 0, cross - 1.95)])
	var y := DecksPlan.DECK
	south = DecksPlan.DECK_SOUTH + DecksPlan.TUNNEL - 3.0
	var west := DecksPlan.DECK_WEST - DecksPlan.TUNNEL + 3.0
	var east := DecksPlan.DECK_EAST + DecksPlan.TUNNEL - 3.0
	_steady([Vector3(14.3, y, south), Vector3(14.3, y, cross + 3.4), Vector3(east, y, cross + 3.4)], DECK_SPEED, 24.0, 7.0)
	_steady([Vector3(10.8, y, south), Vector3(10.8, y, cross - 3.4), Vector3(west, y, cross - 3.4)], DECK_SPEED * 0.9, 30.0, 8.0)
	_steady([Vector3(west, y, cross + 3.4), Vector3(-14.3, y, cross + 3.4), Vector3(-14.3, y, south)], DECK_SPEED, 24.0, 7.0)
	var middle := DecksPlan.fast_line()
	for lane: float in [2.4, 6.0, 9.6]:
		var speed := FAST_SPEED * (1.12 if lane < 3.0 else (1.0 if lane < 7.0 else 0.86))
		_steady(DeckRoad.beside(middle, lane), speed, 58.0, 0.0, TrafficCars.FAST_ROAD, false)
		var back := DeckRoad.beside(middle, -lane)
		back.reverse()
		_steady(back, speed, 58.0, 0.0, TrafficCars.FAST_ROAD, false)


## Every lane jumps to this moment of the clock.
func set_clock(seconds: float) -> void:
	for lane in lanes:
		lane.set_clock(seconds)


## Where the solid cars are, lane by lane.
func jam() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for lane in lanes:
		for car in lane.get_children():
			if car is AnimatableBody3D:
				out.append(car.global_position)
	return out


## Bumper to bumper, as many as fit, whatever each of them is.
func _jam(points: PackedVector3Array) -> void:
	if _scenes.is_empty():
		return
	var flow := LaneFlow.new(points)
	var cars: Array[Node3D] = []
	var starts := PackedFloat32Array()
	var used := 0.0
	while true:
		var body := AnimatableBody3D.new()
		body.sync_to_physics = false  # an animated one stays where it was made, with Jolt in Godot 4.8
		body.name = "Car%d" % cars.size()  # Car7
		add_child(body)
		var car := _add_car(body, TrafficCars.OLD_STREETS, true)
		var box := _size_of(car)
		if used + box.size.z + JAM_GAP > flow.length:
			body.free()
			break
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		(shape.shape as BoxShape3D).size = box.size
		shape.position = box.get_center()
		body.add_child(shape)
		body.set_meta(&"rig", car.get_node(^"Rig"))
		car.position.x = _random.randf_range(-0.12, 0.12)
		cars.append(body)
		# a place on the line is where the car's middle is, and its nose may be further from that than its tail
		starts.append(used + JAM_GAP + box.end.z)
		used += box.size.z + JAM_GAP
	for i in cars.size():
		starts[i] += (flow.length - used) * i / cars.size()
	_add_lane(flow, cars)
	flow.crawl(cars, starts, 11.0)


## The box around a car, seen from the car.
func _size_of(car: Node3D) -> AABB:
	var box := AABB()
	for mesh in MeshNodeUtils.find_mesh_instances(car):
		var part := car.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
		box = part if box.size == Vector3.ZERO else box.merge(part)
	return box


## Cars at one speed, about `gap` metres apart. `turning`: whether their wheels turn, for cars seen up close.
func _steady(points: PackedVector3Array, speed: float, gap: float, radius: float, often := TrafficCars.DECK_STREETS, turning := true) -> void:
	if _scenes.is_empty():
		return
	var flow := LaneFlow.new(points, radius)
	var count := int(flow.length / gap)
	var cars: Array[Node3D] = []
	var starts := PackedFloat32Array()
	for i in count:
		var holder := Node3D.new()
		holder.name = "Car%d" % i  # Car7
		add_child(holder)
		_add_car(holder, often, turning, speed)
		cars.append(holder)
		starts.append((i + _random.randf_range(0.15, 0.85)) * flow.length / count)
	_add_lane(flow, cars)
	flow.cruise(cars, starts, speed)


## The lane's player as the parent of its cars, so that its tracks find them.
func _add_lane(flow: LaneFlow, cars: Array[Node3D]) -> void:
	add_child(flow)
	flow.root_node = NodePath(".")
	for car in cars:
		car.reparent(flow, false)
	lanes.append(flow)


## A car under `holder`, one of those `often` met there, with its lamps on.
func _add_car(holder: Node3D, often: Dictionary, turning: bool, speed := 0.0) -> Node3D:
	var preset := TrafficCars.pick(_scenes, often, _random)
	var added := TrafficCars.add(_scenes[preset], preset, holder, _random, LAMP)
	var car: Node3D = added["car"]
	for mesh in MeshNodeUtils.find_mesh_instances(car):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_materials.dim_glass(mesh)
	var rig: PartTraitRig = added["rig"]
	rig.name = "Rig"
	if turning:
		rig.speed = speed
	else:
		rig.free()
		JoinedParts.join(car)
	return car
