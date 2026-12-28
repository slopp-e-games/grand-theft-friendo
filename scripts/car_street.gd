class_name CarStreet
extends Node3D
## Test street for the car-gen traffic cars: one straight road, cars rolling along it and wrapping round at
## the ends. Owns: which cars drive, their lanes and speeds. For looking at the cars on their own.

@export var car_count := 24
@export var street_length := 240.0
@export var lane_offset := 1.9  ## metres from the centre line to the middle of a lane
@export var speed_range := Vector2(8.0, 13.0)  ## metres per second, picked once per lane
@export var seed_value := 1

## Each: {car: Node3D, speed: float}
var _traffic: Array[Dictionary] = []


func _ready() -> void:
	var scenes := TrafficCars.load_scenes()
	if scenes.is_empty():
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


func _add_car(scene: PackedScene, preset: String, lane: int, along: float, speed: float, random: RandomNumberGenerator) -> void:
	var added := TrafficCars.add(scene, preset, self, random)
	var car: Node3D = added["car"]
	# Right-hand traffic: lane 0 drives toward -Z on the +X side, lane 1 comes back.
	car.position = Vector3(lane_offset if lane == 0 else -lane_offset, 0.0, along)
	car.rotation.y = 0.0 if lane == 0 else PI
	(added["rig"] as PartTraitRig).speed = speed
	_traffic.append({"car": car, "speed": speed})
