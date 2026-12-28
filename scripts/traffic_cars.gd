class_name TrafficCars
extends RefCounted
## Loads the car-gen traffic cars (`built_models.cfg`) and dresses one for the road. Owns: which cars there are
## and what paint they get.

const CAR_DIR := "res://assets/models/cars/"
const MATERIAL_SET := "res://addons/edub_toolkit/rendering/materials/presets/car/"
const PRESETS: Array[String] = ["sedan", "hatch", "suv", "coupe", "pickup", "mini", "police_sedan"]
## Always this paint, so it still reads as a police car.
const FIXED_PAINT := {"police_sedan": Color(0.93, 0.94, 0.97)}
const PAINTS: Array[Color] = [Color(0.45, 0.02, 0.02), Color(0.02, 0.12, 0.45), Color(0.85, 0.85, 0.82),
	Color(0.03, 0.03, 0.035), Color(0.9, 0.55, 0.02), Color(0.05, 0.3, 0.12)]


## Preset name to scene, for the cars that are built. Warns when none is.
static func load_scenes() -> Dictionary:
	var out := {}
	for preset in PRESETS:
		var scene := BuiltModel.load_scene(CAR_DIR + preset + ".traffic.glb")
		if scene != null:
			out[preset] = scene
	if out.is_empty():
		push_warning("TrafficCars: no car is built yet. Open the project in the editor once, with Blender available.")
	return out


## A painted car under `parent`, nose along -Z, standing on y = 0. Returns {"car": Node3D, "rig": PartTraitRig}:
## whoever moves the car sets the rig's `speed` and `steer`, and its wheels follow.
static func add(scene: PackedScene, preset: String, parent: Node3D, random: RandomNumberGenerator) -> Dictionary:
	var car: Node3D = scene.instantiate()
	parent.add_child(car)
	RoleMaterialDispatcher.assign_surface_roles(car, MATERIAL_SET)
	var paint: Color = FIXED_PAINT.get(preset, PAINTS[random.randi() % PAINTS.size()])
	for mesh in MeshNodeUtils.find_mesh_instances(car):
		mesh.set_instance_shader_parameter(&"paint_color", paint)
	var rig := PartTraitRig.new()
	car.add_child(rig)
	return {"car": car, "rig": rig}
