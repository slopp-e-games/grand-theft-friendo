class_name CarStreet
extends Node3D
## A bit of street under the deck, at night, to look at the cars on: the ten of them parked along one side with
## everything that opens, and traffic going past. Owns: who stands where, who drives, and the set around them.
## Not a piece of the city.

@export var car_count := 12
@export var street_length := 120.0
@export var lane_offset := 1.9  ## metres from the centre line to the middle of a lane
@export var speed_range := Vector2(8.0, 12.0)  ## metres per second, picked once per lane
@export var seed_value := 3
@export var parked: Array[String] = ["shard", "skiff", "ledger", "bailiff", "lantern", "relic", "barrow", "crate", "ox", "douser"]

const PARKED_LINE := 7.4  ## metres from the centre line to the parked cars' middles
const PARKED_GAP := 1.6
const PARKED_TURN := 0.42  ## radians the noses point out into the street
const DECK := 7.0  ## metres, the underside of the deck
const SIGN_COLOURS: Array[Color] = [Color(1.0, 0.25, 0.55), Color(0.2, 0.85, 1.0), Color(1.0, 0.62, 0.2), Color(0.55, 0.35, 1.0)]

## Preset name -> the parked car.
var show_cars := {}

var _traffic: Array[Dictionary] = []  ## each: {car: Node3D, speed: float}
var _random := RandomNumberGenerator.new()


## The street, the parked row, then the traffic.
func _ready() -> void:
	_random.seed = seed_value
	_build_set()
	TrafficCars.set_sky(Color(0.05, 0.06, 0.1), Color(0.24, 0.17, 0.13))
	_park()
	_drive()


# Every frame while there is traffic, as only a test street may: the city has CityTraffic for that.
func _process(delta: float) -> void:
	for entry in _traffic:
		var car: Node3D = entry["car"]
		car.position -= car.basis.z * entry["speed"] * delta  # a car's nose is -Z
		car.position.z = wrapf(car.position.z, -street_length / 2.0, street_length / 2.0)


## Opens (1) or shuts (0) whatever opens on a parked car.
func open(preset: String, amount: float, seconds := 1.2) -> void:
	EventBus.emit(PartTraitRequested.new(show_cars[preset], &"hinge", amount, "", seconds))


## Traffic on or off: off, nothing drives between a camera and the parked cars.
func show_traffic(on: bool) -> void:
	for entry in _traffic:
		entry["car"].visible = on


## The full models in a row, each solid, its lamps on.
func _park() -> void:
	var along := 0.0
	var spots := {}
	for preset in parked:
		var scene := BuiltModel.load_scene(TrafficCars.CAR_DIR + preset + ".glb")
		if scene == null:
			continue
		var body := StaticBody3D.new()
		body.name = preset.capitalize()
		add_child(body)
		var car: Node3D = TrafficCars.add(scene, preset, body, _random, 0.8)["car"]
		var parts := VehicleParts.read(car)
		parts.add_shapes(body)
		var room := _length_of(car) * sin(PARKED_TURN) + 2.4 * cos(PARKED_TURN)
		spots[preset] = along + room / 2.0
		along += room + PARKED_GAP
		show_cars[preset] = car
	for preset: String in show_cars:
		var body: Node3D = show_cars[preset].get_parent()
		body.position = Vector3(PARKED_LINE + _length_of(show_cars[preset]) * 0.16, 0.0, along / 2.0 - spots[preset])
		body.rotation.y = PI / 2.0 - PARKED_TURN + PI * 0.12


## Puts the traffic on its two lanes, at an even gap.
func _drive() -> void:
	var scenes := TrafficCars.load_scenes()
	if scenes.is_empty():
		return
	var per_lane := ceili(car_count / 2.0)
	# One speed for a whole lane: nothing here brakes, so a faster car would drive through a slower one.
	var lane_speeds := [_random.randf_range(speed_range.x, speed_range.y), _random.randf_range(speed_range.x, speed_range.y)]
	for i in car_count:
		var lane := i % 2
		var preset := TrafficCars.pick(scenes, TrafficCars.DECK_STREETS if lane == 0 else TrafficCars.OLD_STREETS, _random)
		var added := TrafficCars.add(scenes[preset], preset, self, _random, 1.0)
		var car: Node3D = added["car"]
		TrafficCars.add_beam(car)
		# Right-hand traffic: lane 0 drives toward -Z on the +X side, lane 1 comes back.
		car.position = Vector3(lane_offset if lane == 0 else -lane_offset, 0.0, (floorf(i / 2.0) + 0.5) / per_lane * street_length - street_length / 2.0)
		car.rotation.y = 0.0 if lane == 0 else PI
		(added["rig"] as PartTraitRig).speed = lane_speeds[lane]
		_traffic.append({"car": car, "speed": lane_speeds[lane]})


## Nose to tail, in metres.
static func _length_of(car: Node3D) -> float:
	var box := AABB()
	for mesh in MeshNodeUtils.find_mesh_instances(car):
		box = box.merge(mesh.transform * mesh.get_aabb())
	return box.size.z


## Walls, pillars, the deck overhead with its strip lights, and signs.
func _build_set() -> void:
	var concrete := _surface(Color(0.16, 0.16, 0.17), 0.85)
	var half := street_length / 2.0
	_box(Vector3(0.0, DECK + 0.4, 0.0), Vector3(17.0, 0.8, street_length), concrete)
	for side: float in [-1.0, 1.0]:
		var wall: float = -9.5 if side < 0.0 else 15.5
		_box(Vector3(wall, 6.0, 0.0), Vector3(1.0, 12.0, street_length), concrete)
		for i in int(street_length / 12.0):
			var z := -half + 6.0 + i * 12.0
			if side < 0.0:
				_box(Vector3(-6.2, DECK / 2.0, z), Vector3(0.7, DECK, 0.9), concrete)
			_sign(Vector3(wall - side * 0.56, _random.randf_range(2.6, 5.2), z + _random.randf_range(-3.0, 3.0)), side, i + int(side))
	for i in int(street_length / 8.0):
		var z := -half + 4.0 + i * 8.0
		_box(Vector3(0.0, DECK - 0.06, z), Vector3(0.18, 0.1, 3.4), _surface(Color(1.0, 0.75, 0.45), 0.5, 6.0))
		if i % 2 == 0:
			_lamp(Vector3(0.0, DECK - 0.5, z), Color(1.0, 0.74, 0.46), 9.0, 17.0)


## A lit panel on a wall that throws its colour on the street.
func _sign(at: Vector3, side: float, number: int) -> void:
	var colour := SIGN_COLOURS[posmod(number, SIGN_COLOURS.size())]
	var tall := number % 3 == 0
	var size := Vector3(0.12, 3.2, 0.9) if tall else Vector3(0.12, 0.9, 3.0)
	_box(at, size, _surface(Color(0.02, 0.02, 0.025), 0.4))
	for i in 3:
		var bar := Vector3(0.04, size.y * 0.2 if tall else size.y * 0.62, size.z * 0.62 if tall else size.z * 0.2)
		var step := (float(i) - 1.0) * 0.29
		_box(at - Vector3(side * 0.07, 0.0, 0.0) + (Vector3(0.0, step * size.y, 0.0) if tall else Vector3(0.0, 0.0, step * size.z)), bar, _surface(colour, 0.4, 5.0))
	_lamp(at - Vector3(side * 1.4, 0.0, 0.0), colour, 7.0, 13.0)


## A plain block of the street.
func _box(at: Vector3, size: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	add_child(node)


## A coloured light with no shadow.
func _lamp(at: Vector3, colour: Color, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = colour
	light.light_energy = energy
	light.omni_range = reach
	light.light_specular = 0.25  # else every lamp leaves a white blob on the wet road
	add_child(light)


## A plain material; `glow` makes it a light source to look at.
static func _surface(colour: Color, roughness: float, glow := 0.0) -> StandardMaterial3D:
	var out := StandardMaterial3D.new()
	out.albedo_color = colour
	out.roughness = roughness
	if glow > 0.0:
		out.emission_enabled = true
		out.emission = colour
		out.emission_energy_multiplier = glow
	return out
