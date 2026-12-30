class_name TrashCans
extends Node3D
## Trash cans along the sidewalks, which rock when somebody walks into them and fly when they are kicked (`Kick`). Owns: what a can is made
## of, how heavy it is, and where they stand: worked out from the city's seed, so every machine has the same can
## under the same number. Who moves one, and where it lies afterwards, is the toolkit's `LooseThings`.

const SPACING := 34.0  ## metres of sidewalk to a can
const MOST := 90
const FROM_WALL := 0.55  ## metres in from the sidewalk's outer edge
const HEIGHT := 0.86
const TOP := 0.27  ## radius at the rim
const BOTTOM := 0.22
const MASS := 5.0  ## kilograms, half full
const FIRST_KEY := 1000  ## in `WorldChanges`; can N is this plus N
const STEEL := Color(0.36, 0.4, 0.41)
const DARK := Color(0.16, 0.18, 0.19)

var loose: LooseThings
var cans: Array[RigidBody3D] = []

var _look := _mesh()
var _shape := CylinderShape3D.new()
var _grip := PhysicsMaterial.new()


## The cans' places are part of `changes`.
func _init(changes: WorldChanges) -> void:
	var kind := NetKind.new(2, NetKind.Rule.SHARED)
	kind.near_m = 40.0
	kind.reach_m = 150.0
	kind.max_speed = 40.0
	_shape.height = HEIGHT
	_shape.radius = TOP
	_grip.friction = 0.6
	_grip.bounce = 0.15
	loose = LooseThings.new(kind, changes, FIRST_KEY)
	add_child(loose)


## Puts the cans out. The city must be solid already.
func build(city: CityData, seed_value: int) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	for strip: SidewalkStrip in city.sidewalks:
		if strip.is_corner or strip.outer_line.size() < 2 or strip.curb_line.size() < 2:
			continue
		var outer := PathLine.new(strip.outer_line)
		var curb := PathLine.new(strip.curb_line)
		var along := SPACING * random.randf_range(0.2, 0.8)
		while along < outer.length - 2.0 and cans.size() < MOST:
			var at := outer.at(along)
			at += at.direction_to(curb.at(along / outer.length * curb.length)) * FROM_WALL
			_add(Vector3(at.x, city.get_height_at(at), at.y), random.randf() * TAU)
			along += SPACING * random.randf_range(0.8, 1.3)


## Puts cans at these places, on whatever ground is there.
func build_at(spots: Array[Vector3], seed_value: int) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	for spot in spots:
		_add(spot, random.randf() * TAU)


## Whether a change to a can that somebody asks for is one that can happen in this city.
func is_possible(key: int, data: PackedByteArray, bounds: AABB) -> bool:
	var number := key - FIRST_KEY
	return number >= 0 and number < cans.size() and LooseThings.is_place(data) \
			and bounds.has_point(LooseThings.unpack(data).origin)


## One can, standing square on the ground that is under `at`, so that it doesn't stir by itself.
func _add(at: Vector3, turned: float) -> void:
	var over := at + Vector3.UP * 1.5
	var ray := PhysicsRayQueryParameters3D.create(over, over + Vector3.DOWN * 3.0, 1)
	var ground := get_world_3d().direct_space_state.intersect_ray(ray)
	if ground.is_empty() or ground.normal.y < 0.97:
		return
	var up: Vector3 = ground.normal
	var can := RigidBody3D.new()
	can.name = "Can%d" % cans.size()  # Can17
	can.mass = MASS
	can.physics_material_override = _grip
	can.angular_damp = 0.8
	can.linear_damp = 0.1
	can.set_meta(WorldInteraction.MATERIAL_META, &"metal")
	can.transform = Transform3D(Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, turned), ground.position + up * HEIGHT / 2.0)
	var solid := CollisionShape3D.new()
	solid.shape = _shape
	can.add_child(solid)
	var shown := MeshInstance3D.new()
	shown.mesh = _look
	can.add_child(shown)
	can.add_child(ImpactReporter.new())
	add_child(can)
	loose.add(cans.size(), can)
	cans.append(can)


## A can by its parts: the tapered body, two ribs around it, the rim, the dark inside, the foot.
func _mesh() -> ArrayMesh:
	var out := ArrayMesh.new()
	var steel := SurfaceTool.new()
	var dark := SurfaceTool.new()
	steel.append_from(_tube(TOP - 0.02, BOTTOM, HEIGHT - 0.04), 0, Transform3D())
	for height: float in [-0.16, 0.14]:
		steel.append_from(_ring(lerpf(BOTTOM, TOP - 0.02, height / HEIGHT + 0.5), 0.012), 0, Transform3D(Basis(), Vector3(0, height, 0)))
	steel.append_from(_ring(TOP - 0.02, 0.02), 0, Transform3D(Basis(), Vector3(0, HEIGHT / 2.0 - 0.02, 0)))
	steel.append_from(_ring(BOTTOM, 0.018), 0, Transform3D(Basis(), Vector3(0, 0.018 - HEIGHT / 2.0, 0)))
	dark.append_from(_disc(TOP - 0.03), 0, Transform3D(Basis(), Vector3(0, HEIGHT / 2.0 - 0.09, 0)))
	dark.append_from(_disc(BOTTOM), 0, Transform3D(Basis(), Vector3(0, 0.03 - HEIGHT / 2.0, 0)))
	steel.set_material(_paint(STEEL, 0.75, 0.45))
	dark.set_material(_paint(DARK, 0.0, 0.95))
	steel.commit(out)
	dark.commit(out)
	return out


## The body: open at both ends.
static func _tube(top: float, bottom: float, height: float) -> CylinderMesh:
	var tube := CylinderMesh.new()
	tube.top_radius = top
	tube.bottom_radius = bottom
	tube.height = height
	tube.radial_segments = 24
	tube.rings = 1
	tube.cap_top = false
	tube.cap_bottom = false
	return tube


## A round bead around the body.
static func _ring(radius: float, thick: float) -> TorusMesh:
	var ring := TorusMesh.new()
	ring.inner_radius = radius - thick
	ring.outer_radius = radius + thick
	ring.rings = 24
	ring.ring_segments = 8
	return ring


## What closes it: the rubbish a hand's width under the rim, and the underside.
static func _disc(radius: float) -> CylinderMesh:
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.02
	disc.radial_segments = 24
	disc.rings = 1
	return disc


## One flat paint, seen from both sides.
static func _paint(colour: Color, metal: float, rough: float) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = colour
	paint.metallic = metal
	paint.roughness = rough
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	return paint
