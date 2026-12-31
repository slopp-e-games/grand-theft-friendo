class_name FitMarks
extends RefCounted
## What somebody has fitted, seen on their figure, their own or another player's: rings at the ankles, bands at the
## wrists, a strip over the eyes, a hook at the hip, a pack on the back. Worked out from the moves they have
## (`TraversalState.owned`), which every machine is told anyway. Owns: how each of them looks.

const PACK_MOVES: Array[StringName] = [&"wingsuit", &"jetpack", &"parachute"]

var _figure: WalkerFigure
var _numbers: Dictionary[StringName, int] = {}
var _made: Dictionary[StringName, Array] = {}  ## fitting -> its nodes
var _owned := -1
var _paints: Dictionary[Color, StandardMaterial3D] = {}


## On `figure`, by the numbers that these moves have.
func _init(figure: WalkerFigure, moves: Array[TraversalMove]) -> void:
	_figure = figure
	for move in moves:
		_numbers[move.id] = move.number


## Shows what goes with these moves. While the pack's own wings, jets or canopy are out, the pack isn't there.
func show(state: TraversalState) -> void:
	var is_pack_out := PACK_MOVES.any(func(move: StringName) -> bool: return _numbers[move] == state.move)
	var key := state.owned << 1 | int(is_pack_out)
	if key == _owned:
		return
	_owned = key
	for fitting in Fitting.all():
		var has := fitting.moves.all(func(move: StringName) -> bool: return state.has(_numbers[move]))
		if fitting.id == &"parachute" and state.has(_numbers[&"jetpack"]):
			has = false  # it is in the Wingpack
		if has and not _made.has(fitting.id):
			_made[fitting.id] = _make(fitting.id)
		for part: Node3D in _made.get(fitting.id, []):
			part.visible = has and not (is_pack_out and fitting.slots.has(&"back") and fitting.store == &"gear")


## The fittings that can be seen now.
func shown() -> Array[StringName]:
	var out: Array[StringName] = []
	for id in _made:
		if (_made[id][0] as Node3D).visible:
			out.append(id)
	return out


## The parts of one of them, on the bones they go with.
func _make(id: StringName) -> Array:
	match id:
		&"loft":
			var glow := _glow(Color(0.35, 0.85, 1.0))
			return [_ring(&"foot_l", &"calf_l", 0.078, 0.07, glow), _ring(&"foot_r", &"calf_r", 0.078, 0.05, glow),
				_block(&"spine_03", Vector3(0.0, 0.0, 0.16), Vector3(0.075, 0.075, 0.03), glow)]
		&"threadwrists":
			var glow := _glow(Color(1.0, 0.25, 0.6))
			return [_ring(&"hand_l", &"lowerarm_l", 0.041, 0.03, glow), _ring(&"hand_r", &"lowerarm_r", 0.041, 0.03, glow)]
		&"paint_eyes":
			return [_block(&"head", Vector3(0.0, 0.085, 0.118), Vector3(0.135, 0.022, 0.02), _glow(Color(0.5, 1.0, 0.35)))]
		&"grapple":
			var steel := _paint(Color(0.16, 0.17, 0.2))
			return [_block(&"pelvis", Vector3(-0.205, -0.04, 0.0), Vector3(0.05, 0.2, 0.075), steel),
				_block(&"pelvis", Vector3(-0.205, -0.155, 0.015), Vector3(0.03, 0.05, 0.11), _paint(Color(0.85, 0.42, 0.08)))]
		&"parachute":
			return [_block(&"spine_03", Vector3(0.0, -0.06, -0.19), Vector3(0.27, 0.36, 0.11), _paint(Color(0.75, 0.16, 0.1))),
				_block(&"spine_03", Vector3(0.0, -0.06, -0.25), Vector3(0.2, 0.05, 0.02), _paint(Color(0.9, 0.85, 0.75)))]
		&"wingpack":
			var shell := _paint(Color(0.14, 0.16, 0.22))
			var trim := _paint(Color(0.85, 0.42, 0.08))
			return [_block(&"spine_03", Vector3(0.0, -0.03, -0.18), Vector3(0.18, 0.34, 0.09), _paint(Color(0.1, 0.3, 0.55))),
				_block(&"spine_03", Vector3(-0.13, -0.03, -0.19), Vector3(0.085, 0.38, 0.085), shell), _block(&"spine_03", Vector3(0.13, -0.03, -0.19), Vector3(0.085, 0.38, 0.085), shell),
				_block(&"spine_03", Vector3(-0.13, -0.24, -0.19), Vector3(0.06, 0.05, 0.06), trim), _block(&"spine_03", Vector3(0.13, -0.24, -0.19), Vector3(0.06, 0.05, 0.06), trim)]
	return []


## A band around a limb, a little up from the joint `bone` toward `toward`.
func _ring(bone: StringName, toward: StringName, radius: float, up: float, paint: Material) -> MeshInstance3D:
	var band := CylinderMesh.new()
	band.top_radius = radius
	band.bottom_radius = radius
	band.height = 0.035
	band.radial_segments = 14
	band.rings = 1
	var made := _on(bone, band, paint)
	var skeleton := _figure.skeleton
	var joint := skeleton.get_bone_global_rest(skeleton.find_bone(bone))
	var along := (joint.affine_inverse() * skeleton.get_bone_global_rest(skeleton.find_bone(toward)).origin).normalized()
	made.basis = Basis(Quaternion(Vector3.UP, along))
	made.position = along * up
	return made


## A box, `at` from the joint as the figure stands: x to its left, y up, z ahead.
func _block(bone: StringName, at: Vector3, size: Vector3, paint: Material) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	var made := _on(bone, box, paint)
	made.basis = TraversalGear.upright(_figure, bone)
	made.position = made.basis * at
	return made


## A mesh on a bone.
func _on(bone: StringName, mesh: Mesh, paint: Material) -> MeshInstance3D:
	var holder := BoneAttachment3D.new()
	_figure.skeleton.add_child(holder)
	holder.bone_name = bone
	var made := MeshInstance3D.new()
	made.mesh = mesh
	made.material_override = paint
	made.layers = Looks.LAYER
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(made)
	return made


## Something that shines.
func _glow(colour: Color) -> StandardMaterial3D:
	var made := _paint(colour)
	made.emission_enabled = true
	made.emission = colour
	made.emission_energy_multiplier = 2.4
	return made


## Plain painted metal or cloth, one for each colour.
func _paint(colour: Color) -> StandardMaterial3D:
	if not _paints.has(colour):
		var made := StandardMaterial3D.new()
		made.albedo_color = colour
		made.roughness = 0.5
		made.metallic = 0.2
		_paints[colour] = made
	return _paints[colour]
