class_name BoardGear
extends TraversalGear
## The hoverboard itself: a slab sawn out of a road sign, taped and bolted to two stolen fan pads, with three cans of
## paint strapped to the tail that burn as fuel. Owns: its meshes, what glows, the paint it leaves behind and the shock
## ring of a slam. An original design. It keeps under both feet, so it goes along with every pose.

## How far the soles are off the ground, and how much of that is board.
const LIFT := 0.27
const THICK := 0.05
const LONG := 1.25
const WIDE := 0.3
const DECK := Color(0.09, 0.09, 0.1)
const SIGN := Color(0.95, 0.72, 0.05)
const TAPE := Color(0.62, 0.63, 0.6)
const PADS := Color(1.0, 0.12, 0.42)
## Points of the stripe of paint, one each this many metres.
const STRIPE_POINTS := 48
const STRIPE_EVERY := 0.35
const STRIPE_WIDE := 0.2

var _skeleton: Skeleton3D
var _figure: WalkerFigure
var _glow := _lit(PADS, 2.0)
var _cans: Array[StandardMaterial3D] = []
var _light := OmniLight3D.new()
var _flame := MeshInstance3D.new()
var _ring := MeshInstance3D.new()
var _ring_paint := _lit(PADS, 3.0)
var _stripe := MeshInstance3D.new()
var _points: Array[Transform3D] = []
var _burns := false
var _shock := 0.0


## Stays out of the bones: it is laid under the feet each step.
func fit(figure: WalkerFigure) -> void:
	_figure = figure
	_skeleton = figure.skeleton
	top_level = true
	_slab(Vector3(WIDE, THICK, LONG - 0.36), Vector3.ZERO, 0.0, _matte(DECK))
	for end: float in [-1.0, 1.0]:
		# Kicked up at both ends, the nose cut to a point.
		_slab(Vector3(WIDE * (0.8 if end < 0.0 else 1.0), THICK, 0.24), Vector3(0, 0.035, end * (LONG * 0.5 - 0.09)), end * -0.36, _matte(SIGN))
		_slab(Vector3(WIDE + 0.02, THICK + 0.012, 0.05), Vector3(0, 0.0, end * 0.3), 0.0, _matte(TAPE))
		var pad := TorusMesh.new()
		pad.inner_radius = 0.075
		pad.outer_radius = 0.125
		pad.rings = 24
		pad.ring_segments = 8
		_piece(pad, Vector3(0, -THICK * 0.5 - 0.035, end * 0.37), _glow)
		var hub := CylinderMesh.new()
		hub.top_radius = 0.09
		hub.bottom_radius = 0.05
		hub.height = 0.05
		_piece(hub, Vector3(0, -THICK * 0.5 - 0.02, end * 0.37), _matte(TAPE))
	# What is left of the sign's own stripes.
	for i in 3:
		_slab(Vector3(WIDE * 0.96, 0.004, 0.05), Vector3(0, THICK * 0.5, -0.16 + i * 0.16), 0.0, _matte(SIGN))
	for i in 3:
		var paint := _lit(PADS, 0.6)
		var can := CylinderMesh.new()
		can.top_radius = 0.03
		can.bottom_radius = 0.03
		can.height = 0.15
		_piece(can, Vector3((i - 1) * 0.075, THICK * 0.5 + 0.035, LONG * 0.5 - 0.17), paint).rotation.x = PI * 0.5
		_cans.append(paint)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.07
	cone.bottom_radius = 0.0
	cone.height = 1.0
	cone.cap_top = false
	var fire := ShaderMaterial.new()
	fire.shader = load("res://addons/edub_toolkit/traversal/gear/jet_flame.gdshader")
	_flame.mesh = cone
	_flame.material_override = fire
	_flame.rotation.x = -PI * 0.5
	_flame.position = Vector3(0, 0.03, LONG * 0.5 + 0.35)
	_flame.visible = false
	add_child(_flame)
	_light.light_color = PADS
	_light.light_energy = 0.7
	_light.omni_range = 1.6
	_light.position.y = -0.12
	add_child(_light)
	var wave := TorusMesh.new()
	wave.inner_radius = 0.93
	wave.outer_radius = 1.0
	wave.rings = 40
	wave.ring_segments = 6
	_ring.mesh = wave
	_ring_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring.material_override = _ring_paint
	_ring.top_level = true
	_ring.visible = false
	add_child(_ring)
	_stripe.mesh = ImmediateMesh.new()
	var wet := _lit(PADS, 0.9)
	wet.vertex_color_use_as_albedo = true
	wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wet.cull_mode = BaseMaterial3D.CULL_DISABLED
	_stripe.material_override = wet
	_stripe.top_level = true
	add_child(_stripe)
	for drawn: MeshInstance3D in [_ring, _stripe, _flame]:
		drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## What it looks like now, as `HoverBoard.show` has it. `phase` is the charge, how far a shock is, or the cans.
func ride(on: BoardMotion.On, doing: HoverBoard.Doing, phase: float, burns: bool, velocity: Vector3) -> void:
	if doing in [HoverBoard.Doing.NOTHING, HoverBoard.Doing.BRAKE]:
		for i in _cans.size():
			var full := i < roundi(phase * _cans.size())
			_cans[i].albedo_color = PADS if full else DECK
			_cans[i].emission_energy_multiplier = 0.6 if full else 0.0
	var strong := 2.0 + (3.5 * phase if doing == HoverBoard.Doing.CHARGE else (4.0 if burns or doing == HoverBoard.Doing.SLAM else 0.0))
	_glow.emission_energy_multiplier = strong
	_light.light_energy = strong * 0.35
	_burns = burns
	_flame.visible = burns
	if doing == HoverBoard.Doing.QUAKE and _shock <= 0.0:
		_ring.global_transform = Transform3D(Basis.IDENTITY, _figure.global_position + Vector3.UP * 0.06)
	_shock = 1.0 - phase if doing == HoverBoard.Doing.QUAKE else 0.0
	_ring.visible = _shock > 0.0
	if _ring.visible:
		_ring.scale = Vector3.ONE * lerpf(HoverBoard.SHOCK_MOST, 0.4, _shock)
		_ring_paint.albedo_color.a = _shock
	_lay_down(on, velocity)


## Under both feet, along the line through them; and the paint behind it.
func _lay_down(on: BoardMotion.On, velocity: Vector3) -> void:
	var left := _sole("foot_l")
	var right := _sole("foot_r")
	var up := (left[1] + right[1] as Vector3).normalized()
	var along := (left[0] - right[0]) as Vector3
	along = (along - up * along.dot(up)).normalized()
	if not along.is_normalized() or not up.is_normalized():
		return
	global_transform = Transform3D(Basis(along.cross(up), up, -along), (left[0] + right[0]) * 0.5 - up * THICK * 0.5)
	if _burns and on != BoardMotion.On.AIR and velocity.length() > 1.0:
		var place := global_position - up * (LIFT - THICK - 0.03)
		if _points.is_empty() or _points[-1].origin.distance_to(place) > STRIPE_EVERY:
			_points.append(Transform3D(Basis(velocity.normalized().cross(up).normalized(), up, Vector3.ZERO), place))
	elif not _points.is_empty() and _points[-1].basis.x != Vector3.ZERO:
		_points.append(Transform3D(Basis(Vector3.ZERO, up, Vector3.ZERO), _points[-1].origin))
	if _points.size() > STRIPE_POINTS or not _burns and not _points.is_empty():
		_points.pop_front()
	_draw_stripe()


## The stripe as one strip, thinner and paler toward its end.
func _draw_stripe() -> void:
	var mesh := _stripe.mesh as ImmediateMesh
	mesh.clear_surfaces()
	if _points.size() < 3:
		return
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	_stripe.global_transform = Transform3D.IDENTITY
	for i in _points.size():
		var share := smoothstep(0.0, 0.5, float(i) / _points.size())
		for side: float in [-1.0, 1.0]:
			mesh.surface_set_color(Color(PADS, share))
			mesh.surface_set_normal(_points[i].basis.y)
			mesh.surface_add_vertex(_points[i].origin + _points[i].basis.x * side * STRIPE_WIDE * 0.5 * (0.4 + 0.6 * share))
	mesh.surface_end()


## Where a sole is and what is up to it: [place, up].
func _sole(bone: String) -> Array:
	var at := _skeleton.find_bone(bone)
	var rest := _skeleton.get_bone_global_rest(at)
	var turned := _skeleton.get_bone_global_pose(at) * rest.affine_inverse()
	var here := _skeleton.global_transform
	return [here * (turned * Vector3(rest.origin.x, 0.0, rest.origin.z)), (here.basis * turned.basis * Vector3.UP).normalized()]


## A box of the board, tipped about its width.
func _slab(size: Vector3, at: Vector3, tipped: float, paint: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_piece(mesh, at, paint).rotation.x = tipped


## Any piece of the board.
func _piece(mesh: Mesh, at: Vector3, paint: Material) -> MeshInstance3D:
	var drawn := MeshInstance3D.new()
	drawn.mesh = mesh
	drawn.position = at
	drawn.material_override = paint
	add_child(drawn)
	return drawn


## A matte paint.
static func _matte(colour: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = colour
	paint.roughness = 0.65
	return paint


## One that gives light.
static func _lit(colour: Color, strong: float) -> StandardMaterial3D:
	var paint := _matte(colour)
	paint.emission_enabled = true
	paint.emission = colour
	paint.emission_energy_multiplier = strong
	return paint
