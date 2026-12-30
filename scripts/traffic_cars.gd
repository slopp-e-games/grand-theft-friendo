class_name TrafficCars
extends RefCounted
## Loads the cars (`built_models.cfg`) and dresses one for the road. Owns: which cars there are, where each is
## at home in the city, and what paint and lights they get.
##
## The city's own ten are described in `config/cars/`. The seven smooth ones from the toolkit still build
## (`SMOOTH`), but don't drive here: beside the others they look like another game's.

const CAR_DIR := "res://assets/models/cars/"
const MATERIAL_SET := "res://addons/edub_toolkit/rendering/materials/presets/car/"
const PRESETS: Array[String] = ["barrow", "crate", "relic", "lantern", "ledger", "bailiff", "skiff", "shard", "ox", "douser"]
const SMOOTH: Array[String] = ["sedan", "hatch", "suv", "coupe", "pickup", "mini", "police_sedan"]
## How often each car is met: on the old streets below, on the deck's streets, and on the fast road, which
## heavy vehicles don't use.
const OLD_STREETS := {"barrow": 5, "relic": 5, "crate": 3, "ox": 2, "lantern": 2, "bailiff": 1, "douser": 1}
const DECK_STREETS := {"lantern": 5, "ledger": 3, "relic": 2, "crate": 3, "barrow": 2, "bailiff": 2, "skiff": 2, "shard": 1}
const FAST_ROAD := {"shard": 3, "ledger": 4, "skiff": 3, "lantern": 3, "relic": 2, "bailiff": 2}
## The paints a car comes in. One that isn't here takes any of `PAINTS`.
const OWN_PAINTS := {
	"lantern": [Color(0.91, 0.68, 0.15)],
	"bailiff": [Color(0.77, 0.79, 0.81)],
	"douser": [Color(0.74, 0.15, 0.13)],
	"police_sedan": [Color(0.93, 0.94, 0.97)],
	"ledger": [Color(0.11, 0.12, 0.16), Color(0.16, 0.08, 0.09), Color(0.3, 0.31, 0.33)],
	"relic": [Color(0.48, 0.5, 0.4), Color(0.56, 0.44, 0.33), Color(0.36, 0.46, 0.52), Color(0.6, 0.57, 0.5)],
	"barrow": [Color(0.25, 0.57, 0.56), Color(0.78, 0.42, 0.24), Color(0.68, 0.66, 0.55), Color(0.55, 0.3, 0.42)],
	"crate": [Color(0.58, 0.61, 0.64), Color(0.2, 0.22, 0.26), Color(0.32, 0.4, 0.5)],
	"ox": [Color(0.64, 0.58, 0.48), Color(0.4, 0.27, 0.2), Color(0.26, 0.36, 0.4)],
	"shard": [Color(0.74, 0.15, 0.15), Color(0.88, 0.9, 0.93), Color(0.08, 0.09, 0.12), Color(0.35, 0.15, 0.6)],
	"skiff": [Color(0.88, 0.6, 0.15), Color(0.12, 0.45, 0.62), Color(0.62, 0.72, 0.18)],
}
const PAINTS: Array[Color] = [Color(0.45, 0.02, 0.02), Color(0.02, 0.12, 0.45), Color(0.85, 0.85, 0.82),
	Color(0.03, 0.03, 0.035), Color(0.9, 0.55, 0.02), Color(0.05, 0.3, 0.12)]


## Preset name to scene, for those of `presets` that are built. Warns when none is.
static func load_scenes(presets: Array = PRESETS) -> Dictionary:
	var out := {}
	for preset: String in presets:
		var scene := BuiltModel.load_scene(CAR_DIR + preset + ".traffic.glb")
		if scene != null:
			out[preset] = scene
	if out.is_empty():
		push_warning("TrafficCars: no car is built yet. Open the project in the editor once, with Blender available.")
	return out


## One of `scenes` by the shares in `often` (OLD_STREETS and so on). "" when none of them is built.
static func pick(scenes: Dictionary, often: Dictionary, random: RandomNumberGenerator) -> String:
	var names := often.keys().filter(func(preset: String) -> bool: return scenes.has(preset))
	if names.is_empty():
		return ""
	return names[random.rand_weighted(PackedFloat32Array(names.map(func(preset: String) -> float: return often[preset])))]


## A painted car under `parent`, nose along -Z, standing on y = 0. Returns {"car": Node3D, "rig": PartTraitRig}:
## whoever moves the car sets the rig's `speed` and `steer`, and its wheels follow. `lamps` is how bright the
## head and tail lamps are, 0 off to 1; the light strips are always on.
static func add(scene: PackedScene, preset: String, parent: Node3D, random: RandomNumberGenerator, lamps := 0.0) -> Dictionary:
	var car: Node3D = scene.instantiate()
	parent.add_child(car)
	RoleMaterialDispatcher.assign_surface_roles(car, MATERIAL_SET)
	var paints: Array = OWN_PAINTS.get(preset, PAINTS)
	var paint: Color = paints[random.randi() % paints.size()]
	for mesh in MeshNodeUtils.find_mesh_instances(car):
		mesh.set_instance_shader_parameter(&"paint_color", paint)
	var rig := PartTraitRig.new()
	car.add_child(rig)
	if lamps > 0.0:
		light(car, lamps)
	return {"car": car, "rig": rig}


## Turns a car's head and tail lamps on (1) or off (0), whether it is a traffic model or the full one.
static func light(car: Node3D, amount: float) -> void:
	EventBus.emit(PartTraitRequested.new(car, &"light", amount, "light.head"))
	EventBus.emit(PartTraitRequested.new(car, &"light", amount * 0.6, "light.tail"))


## One soft light ahead of the car for both its head lamps: a traffic model's lenses glow but light nothing.
static func add_beam(car: Node3D) -> void:
	var front := 0.0
	for mesh in MeshNodeUtils.find_mesh_instances(car):
		front = minf(front, (mesh.transform * mesh.get_aabb()).position.z)
	var beam := SpotLight3D.new()
	beam.position = Vector3(0.0, 0.7, front - 0.1)
	beam.rotation.x = deg_to_rad(-7.0)
	beam.light_color = Color(1.0, 0.95, 0.85)
	beam.light_energy = 5.0
	beam.spot_range = 20.0
	beam.spot_angle = 38.0
	car.add_child(beam)


## What every car's windows mirror: they fake a sky, and a day's sky looks wrong at night. Once per place, for all cars.
static func set_sky(high: Color, low: Color, sun := 0.0) -> void:
	var glass: ShaderMaterial = load(MATERIAL_SET + "glass.tres")
	for part: StringName in [&"sky_zenith", &"ground_bottom"]:
		glass.set_shader_parameter(part, high)
	for part: StringName in [&"sky_horizon", &"ground_horizon"]:
		glass.set_shader_parameter(part, low)
	glass.set_shader_parameter(&"sun_intensity", sun)
