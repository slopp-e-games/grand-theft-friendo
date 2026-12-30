class_name SkateGear
extends TraversalGear
## How the skates look on somebody: a pair of clip-on soles with two fat wheels each, a light strip, three paint
## cans on the belt that show how many are full, and sparks from a rail. Owns: these meshes and where they sit on
## the skeleton. An original design: nothing of it is from another game.

const SOLE := Color(0.12, 0.12, 0.14)
const WHEEL := Color(0.95, 0.95, 0.92)
const EMPTY := Color(0.16, 0.16, 0.18)
## The wheels' size, and how far they lift the foot.
const WHEEL_RADIUS := 0.045
const LIFT := 0.075

## The strip and the cans.
const COLOUR := Color(0.05, 0.85, 0.9)

var _parts: Array[Node3D] = []
var _wheels: Array[Node3D] = []
var _cans: Array[StandardMaterial3D] = []
var _strip := StandardMaterial3D.new()
var _sparks: Array[GPUParticles3D] = []
var _skeleton: Skeleton3D


## Sits on both feet and the hips of the figure.
func fit(figure: WalkerFigure) -> void:
	_skeleton = figure.skeleton
	_strip.albedo_color = COLOUR
	_strip.emission_enabled = true
	_strip.emission = COLOUR
	_strip.emission_energy_multiplier = 1.2
	for side: String in ["foot_l", "foot_r"]:
		_shoe(side)
	_belt()
	_show_parts()


## Comes and goes with the rest.
func use(wanted: bool, delta: float) -> void:
	super(wanted, delta)
	_show_parts()


## The parts hang on bones of their own, so they are shown and hidden one by one.
func _show_parts() -> void:
	for part in _parts:
		part.visible = visible
	if not visible:
		for spark in _sparks:
			spark.emitting = false


## Lights as many cans as are full.
func show_cans(full: int) -> void:
	for i in _cans.size():
		var on := i < full
		_cans[i].albedo_color = COLOUR if on else EMPTY
		_cans[i].emission_enabled = on
		_cans[i].emission = COLOUR
		_cans[i].emission_energy_multiplier = 0.5


## Turns the wheels by this many metres rolled, and throws sparks while `grinding`.
func roll(metres: float, grinding: bool) -> void:
	for wheel in _wheels:
		wheel.rotate_object_local(Vector3.UP, metres / WHEEL_RADIUS)
	for spark in _sparks:
		spark.emitting = grinding


## One sole with its wheels, under a foot at rest, whichever way that bone points.
func _shoe(bone: String) -> void:
	var at := _skeleton.find_bone(bone)
	var ankle := _skeleton.get_bone_global_rest(at)
	var holder := BoneAttachment3D.new()
	holder.bone_name = bone
	_skeleton.add_child(holder)
	_parts.append(holder)
	# In the skeleton's own axes: up is up and +Z ahead, on the ground below the ankle.
	var shoe := Node3D.new()
	var ground := Vector3(ankle.origin.x, 0.0, ankle.origin.z)
	shoe.transform = ankle.affine_inverse() * Transform3D(Basis.IDENTITY, ground)
	holder.add_child(shoe)
	_box(shoe, Vector3(0.1, 0.03, 0.29), Vector3(0, -0.012, 0.055), _paint(SOLE))
	_box(shoe, Vector3(0.106, 0.012, 0.26), Vector3(0, -0.012, 0.055), _strip)
	_box(shoe, Vector3(0.105, 0.07, 0.05), Vector3(0, 0.03, -0.075), _paint(SOLE))
	_box(shoe, Vector3(0.108, 0.05, 0.035), Vector3(0, 0.045, 0.06), _paint(SOLE))
	for ahead: float in [-0.055, 0.155]:
		var wheel := MeshInstance3D.new()
		var round := CylinderMesh.new()
		round.top_radius = WHEEL_RADIUS
		round.bottom_radius = WHEEL_RADIUS
		round.height = 0.055
		round.radial_segments = 14
		wheel.mesh = round
		wheel.material_override = _paint(WHEEL)
		wheel.transform = Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0, -LIFT + WHEEL_RADIUS, ahead))
		shoe.add_child(wheel)
		_wheels.append(wheel)
	_sparks.append(_spark(shoe))


## Three cans across the small of the back.
func _belt() -> void:
	var at := _skeleton.find_bone("pelvis")
	var hips := _skeleton.get_bone_global_rest(at)
	var holder := BoneAttachment3D.new()
	holder.bone_name = "pelvis"
	_skeleton.add_child(holder)
	_parts.append(holder)
	var belt := Node3D.new()
	belt.transform = hips.affine_inverse() * Transform3D(Basis.IDENTITY, hips.origin + Vector3(0, 0.09, 0))
	holder.add_child(belt)
	for i in 3:
		var paint := StandardMaterial3D.new()
		var can := MeshInstance3D.new()
		var body := CylinderMesh.new()
		body.top_radius = 0.03
		body.bottom_radius = 0.03
		body.height = 0.15
		body.radial_segments = 12
		can.mesh = body
		can.material_override = paint
		can.position = Vector3((i - 1) * 0.085, 0.0, -0.15)
		belt.add_child(can)
		_box(can, Vector3(0.022, 0.03, 0.022), Vector3(0, 0.09, 0), _paint(SOLE))
		_cans.append(paint)


## Sparks that fly back from under a sole.
func _spark(shoe: Node3D) -> GPUParticles3D:
	var sparks := GPUParticles3D.new()
	sparks.amount = 40
	sparks.lifetime = 0.35
	sparks.emitting = false
	sparks.position = Vector3(0, -LIFT, 0.0)
	var how := ParticleProcessMaterial.new()
	how.direction = Vector3(0, 0.6, -1)
	how.spread = 28.0
	how.initial_velocity_min = 1.5
	how.initial_velocity_max = 4.5
	how.gravity = Vector3(0, -9.8, 0)
	how.scale_min = 0.5
	how.scale_max = 1.2
	sparks.process_material = how
	var streak := BoxMesh.new()
	streak.size = Vector3(0.012, 0.012, 0.05)
	var hot := StandardMaterial3D.new()
	hot.albedo_color = Color(1.0, 0.85, 0.5)
	hot.emission_enabled = true
	hot.emission = Color(1.0, 0.7, 0.3)
	hot.emission_energy_multiplier = 4.0
	streak.material = hot
	sparks.draw_pass_1 = streak
	shoe.add_child(sparks)
	return sparks


## A plain box on `parent`.
func _box(parent: Node3D, size: Vector3, at: Vector3, paint: Material) -> void:
	var drawn := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	drawn.mesh = mesh
	drawn.position = at
	drawn.material_override = paint
	parent.add_child(drawn)


## A matte paint.
func _paint(colour: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = colour
	paint.roughness = 0.6
	return paint
