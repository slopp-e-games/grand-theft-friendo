class_name CarStreet
extends Node3D
## Test street for the car-gen traffic cars: one straight road, cars rolling along it and wrapping round at
## the ends. Owns: which cars drive, their lanes, speeds and paint. Stands in until city-gen's streets are here.

const CAR_DIR := "res://assets/models/cars/"
const MATERIAL_SET := "res://addons/edub_toolkit/rendering/materials/presets/car/"
const PRESETS: Array[String] = ["sedan", "hatch", "suv", "coupe", "pickup", "mini", "police_sedan"]
## Always this paint, so it still reads as a police car.
const FIXED_PAINT := {"police_sedan": Color(0.93, 0.94, 0.97)}
const PAINTS: Array[Color] = [Color(0.45, 0.02, 0.02), Color(0.02, 0.12, 0.45), Color(0.85, 0.85, 0.82),
	Color(0.03, 0.03, 0.035), Color(0.9, 0.55, 0.02), Color(0.05, 0.3, 0.12)]

@export var car_count := 24
@export var street_length := 240.0
@export var lane_offset := 1.9  ## metres from the centre line to the middle of a lane
@export var speed_range := Vector2(8.0, 13.0)  ## metres per second, picked once per lane
@export var seed_value := 1

## Each: {car: Node3D, speed: float}
var _traffic: Array[Dictionary] = []


func _ready() -> void:
	var scenes := _load_cars()
	if scenes.is_empty():
		push_warning("CarStreet: no car is built yet. Open the project in the editor once, with Blender available.")
		return
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var names := scenes.keys()
	var per_lane := ceili(car_count / 2.0)
	# One speed for a whole lane: nothing here brakes, so a faster car would drive through a slower one.
	var lane_speeds := [random.randf_range(speed_range.x, speed_range.y), random.randf_range(speed_range.x, speed_range.y)]
	for i in car_count:
		var preset: String = names[i % names.size()]
		var lane := i % 2
		var along := (floorf(i / 2.0) + 0.5) / per_lane * street_length - street_length / 2.0
		_add_car(scenes[preset], preset, lane, along, lane_speeds[lane], random)


func _process(delta: float) -> void:
	for entry in _traffic:
		var car: Node3D = entry["car"]
		car.position -= car.basis.z * entry["speed"] * delta  # a car's nose is -Z
		car.position.z = wrapf(car.position.z, -street_length / 2.0, street_length / 2.0)


func _load_cars() -> Dictionary:
	var out := {}
	for preset in PRESETS:
		var scene := BuiltModel.load_scene(CAR_DIR + preset + ".traffic.glb")
		if scene != null:
			out[preset] = scene
	return out


func _add_car(scene: PackedScene, preset: String, lane: int, along: float, speed: float, random: RandomNumberGenerator) -> void:
	var car: Node3D = scene.instantiate()
	add_child(car)
	# Right-hand traffic: lane 0 drives toward -Z on the +X side, lane 1 comes back.
	car.position = Vector3(lane_offset if lane == 0 else -lane_offset, 0.0, along)
	car.rotation.y = 0.0 if lane == 0 else PI
	RoleMaterialDispatcher.assign_surface_roles(car, MATERIAL_SET)
	var paint: Color = FIXED_PAINT.get(preset, PAINTS[random.randi() % PAINTS.size()])
	for mesh in MeshNodeUtils.find_mesh_instances(car):
		mesh.set_instance_shader_parameter(&"paint_color", paint)
	var rig := PartTraitRig.new()
	car.add_child(rig)
	rig.speed = speed
	_traffic.append({"car": car, "speed": speed})

