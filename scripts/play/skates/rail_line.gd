class_name RailLine
extends Path3D
## Puts something to grind in a scene: its curve is the line the feet follow, along the top of whatever is there.
## Owns: being on the shared `RailMap` for as long as it is in the scene. Draw a rail's look yourself, or let `tube`
## draw a plain one.

## The rails of the world being played in.
static var here := RailMap.new()

## Radius of the plain tube drawn under the line, 0 for none.
@export var tube := 0.0
@export var colour := Color(0.75, 0.78, 0.8)
## Whether the end joins the start.
@export var loop := false

var _rail: GrindRail


## A rail through `points`, in the scene's own metres.
static func through(points: PackedVector3Array, p_tube := 0.04, p_colour := Color(0.75, 0.78, 0.8), p_loop := false) -> RailLine:
	var line := RailLine.new()
	line.curve = Curve3D.new()
	for point in points:
		line.curve.add_point(point)
	line.tube = p_tube
	line.colour = p_colour
	line.loop = p_loop
	return line


## On the map from now on.
func _enter_tree() -> void:
	var points := PackedVector3Array()
	for point in curve.get_baked_points() if _is_bent() else _corners():
		points.append(global_transform * point)
	_rail = GrindRail.new(points, loop)
	here.add(_rail)


## Off the map.
func _exit_tree() -> void:
	here.remove(_rail)


## Draws the tube.
func _ready() -> void:
	if tube <= 0.0:
		return
	var points := _rail.points
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 8
	var rings := points.size() + (1 if loop else 0)
	for i in rings:
		var way := _rail.way(_rail.nearest(points[i % points.size()]))
		var right := way.cross(Vector3.UP).normalized()
		var up := right.cross(way)
		for side in SIDES:
			var out := right * cos(side * TAU / SIDES) + up * sin(side * TAU / SIDES)
			mesh.set_normal(out)
			mesh.add_vertex(to_local(points[i % points.size()] + (out - up) * tube))
	for i in rings - 1:
		for side in SIDES:
			var a := i * SIDES + side
			var b := i * SIDES + (side + 1) % SIDES
			for corner: int in [a, b, a + SIDES, b, b + SIDES, a + SIDES]:
				mesh.add_index(corner)
	var drawn := MeshInstance3D.new()
	drawn.mesh = mesh.commit()
	var metal := StandardMaterial3D.new()
	metal.albedo_color = colour
	metal.metallic = 0.6
	metal.roughness = 0.35
	metal.cull_mode = BaseMaterial3D.CULL_DISABLED
	drawn.material_override = metal
	add_child(drawn)


## Whether the curve has handles, so that it runs in bends between its points.
func _is_bent() -> bool:
	for i in curve.point_count:
		if curve.get_point_in(i) != Vector3.ZERO or curve.get_point_out(i) != Vector3.ZERO:
			return true
	return false


## The curve's own points.
func _corners() -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in curve.point_count:
		out.append(curve.get_point_position(i))
	return out
