class_name BoxPerson
extends Node3D
## A stand-in person: one box per bone on the toolkit's two-legged skeleton (`PegFigure`'s, the standard bone names),
## in clothes of its own colours. Faces +Z, about 1.75 m tall. Owns: the size and colour role of each box.
##
## Everything outside this file only needs a scene with a `Skeleton3D` on those bone names, so a MakeHuman character
## takes its place through `CityCrowd.bodies`.

const SHIRTS: Array[Color] = [Color(0.72, 0.16, 0.14), Color(0.14, 0.34, 0.62), Color(0.9, 0.72, 0.2),
	Color(0.2, 0.5, 0.3), Color(0.86, 0.86, 0.84), Color(0.45, 0.24, 0.55), Color(0.9, 0.45, 0.15), Color(0.2, 0.55, 0.6)]
const TROUSERS: Array[Color] = [Color(0.12, 0.16, 0.28), Color(0.16, 0.16, 0.17), Color(0.42, 0.36, 0.27), Color(0.3, 0.31, 0.34)]
const SKIN := Color(0.62, 0.62, 0.62)  ## the plain gray of a stand-in
## Bone: [box middle from the joint, box size, colour role]. The left side is mirrored to the right.
## A role is a vertex colour: red the shirt, green the trousers, blue the skin.
const SHIRT := Color(1, 0, 0)
const LEGS := Color(0, 1, 0)
const BARE := Color(0, 0, 1)
const SHOES := Color(0, 0, 0)
const BOXES := {
	"pelvis": [Vector3(0, 0.03, 0), Vector3(0.31, 0.2, 0.2), LEGS],
	"spine_01": [Vector3(0, 0.06, 0), Vector3(0.28, 0.14, 0.18), SHIRT],
	"spine_03": [Vector3(0, -0.01, 0), Vector3(0.36, 0.3, 0.22), SHIRT],
	"neck_01": [Vector3(0, 0.02, 0), Vector3(0.1, 0.1, 0.1), BARE],
	"head": [Vector3(0, 0.1, 0.01), Vector3(0.18, 0.23, 0.2), BARE],
	"thigh_l": [Vector3(0, -0.2, 0.01), Vector3(0.14, 0.42, 0.15), LEGS],
	"calf_l": [Vector3(0, -0.2, -0.01), Vector3(0.11, 0.4, 0.12), LEGS],
	"foot_l": [Vector3(0, -0.035, 0.06), Vector3(0.1, 0.09, 0.26), SHOES],
	"upperarm_l": [Vector3(0.035, -0.135, -0.007), Vector3(0.1, 0.31, 0.11), SHIRT],
	"lowerarm_l": [Vector3(0.02, -0.125, 0.017), Vector3(0.08, 0.27, 0.085), BARE],
	"hand_l": [Vector3(0.008, -0.07, 0.01), Vector3(0.05, 0.16, 0.09), BARE],
}
const CLOTHES := preload("res://scripts/people/box_person.gdshader")

static var _bones: PackedScene  ## the skeleton; a node held here would outlive the game
static var _mesh: ArrayMesh
static var _skin: Skin

var skeleton: Skeleton3D


func _init() -> void:
	if _bones == null:
		_make_shared()
	skeleton = _bones.instantiate()
	add_child(skeleton)
	var body := MeshInstance3D.new()
	body.name = "Boxes"
	body.mesh = _mesh
	body.skin = _skin
	skeleton.add_child(body)
	body.skeleton = NodePath("..")  # not the default since Godot 4.6; without it the boxes stand still


func dress(random: RandomNumberGenerator) -> void:
	var body: MeshInstance3D = skeleton.get_node("Boxes")
	body.set_instance_shader_parameter(&"shirt", SHIRTS[random.randi() % SHIRTS.size()])
	body.set_instance_shader_parameter(&"trousers", TROUSERS[random.randi() % TROUSERS.size()])
	body.set_instance_shader_parameter(&"skin", SKIN * random.randf_range(0.75, 1.1))


## One skeleton, mesh and skin for everyone: each person only adds its own pose and colours.
static func _make_shared() -> void:
	var figure := PegFigure.new()
	var bones := figure.skeleton  # its pegs are nobody's `owner`, so they stay out of the packed scene
	_bones = PackedScene.new()
	_bones.pack(bones)
	_skin = bones.create_skin_from_rest_transforms()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for bone: String in BOXES:
		var spec: Array = BOXES[bone]
		_add_box(tool, bones, bone, spec[0], spec)
		if bone.ends_with("_l"):
			_add_box(tool, bones, bone.trim_suffix("_l") + "_r", spec[0] * Vector3(-1, 1, 1), spec)
	figure.free()
	_mesh = tool.commit()
	var material := ShaderMaterial.new()
	material.shader = CLOTHES
	_mesh.surface_set_material(0, material)


static func _add_box(tool: SurfaceTool, bones: Skeleton3D, bone: String, middle: Vector3, spec: Array) -> void:
	var index := bones.find_bone(bone)
	var at := bones.get_bone_global_rest(index) * middle
	var box := BoxMesh.new()
	box.size = spec[1]
	var faces := box.get_mesh_arrays()
	for i: int in faces[Mesh.ARRAY_INDEX]:
		tool.set_color(spec[2])
		tool.set_normal(faces[Mesh.ARRAY_NORMAL][i])
		tool.set_bones(PackedInt32Array([index, 0, 0, 0]))
		tool.set_weights(PackedFloat32Array([1.0, 0.0, 0.0, 0.0]))
		tool.add_vertex(at + faces[Mesh.ARRAY_VERTEX][i])
