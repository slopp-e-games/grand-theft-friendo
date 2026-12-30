class_name CityBuildings
extends Node3D
## Draws city-gen's composed buildings, windows, doors and trim included, and makes them solid. Owns: the colours,
## and how the parts are batched: one mesh per wall and roof, one MultiMesh per colour for everything that is a
## plain box or quad.
##
## A building's frame is city-gen's: ground at y = 0, front along +Z (`CityComposition.frame`).

const DETAIL := "close"  ## the BuildingRealizer profile that has windows and doors
const WALLS: Array[Color] = [Color(0.50, 0.25, 0.19), Color(0.62, 0.42, 0.30), Color(0.72, 0.64, 0.52),
	Color(0.55, 0.55, 0.54), Color(0.42, 0.44, 0.48), Color(0.66, 0.60, 0.55), Color(0.36, 0.22, 0.18),
	Color(0.58, 0.63, 0.62)]
const ROOFS: Array[Color] = [Color(0.27, 0.26, 0.26), Color(0.36, 0.33, 0.31), Color(0.34, 0.2, 0.16)]
const GLASS := Color(0.12, 0.17, 0.23)
## City-gen's cornices end level with the roof they frame; this much lower, the two do not flicker.
const CORNICE_DROP := 0.06
const SHOP_SIGN := Color(0.75, 0.2, 0.12)

var _materials := {}


## Building by building; city data is only read.
func build(city: CityData) -> void:
	var boxes := {}  # [colour role, unit mesh] -> Array[Transform3D]
	var body := StaticBody3D.new()
	body.name = "Walls"
	add_child(body)
	for building in city.buildings:
		var frame := CityComposition.frame(building)
		frame.origin.y = city.get_height_at(building.get_center())
		if building.composition == null:
			_add_plain(building, frame.origin.y, body)
			continue
		for part in BuildingRealizer.instances(building.composition, DETAIL):
			var kind: String = part["kind"]
			var at: Transform3D = frame * (part["xform"] as Transform3D)
			if kind == "trim.cornice":
				at.origin.y -= CORNICE_DROP
			if part["mesh"] is PrimitiveMesh:
				(boxes.get_or_add([part["colour"], part["mesh"]], []) as Array).append(at)
				continue
			_add_mesh(part["mesh"], at, _colour_of(kind, part["colour"], building.id), part["colour"])
			# The mass has no lid: the roof is what somebody lands on.
			if kind.begins_with("mass") or kind.begins_with("roof"):
				_add_solid(part["mesh"], at, body)
	for key: Array in boxes:
		_add_batch(key[1], boxes[key], BuildingRealizer.COLOURS[key[0]] if key[0] != "window" else GLASS, key[0])


func _colour_of(kind: String, role: String, id: int) -> Color:
	if kind.begins_with("roof."):
		return ROOFS[posmod(id * 7, ROOFS.size())]
	if role == "mass":
		return WALLS[posmod(id * 5 + id / 8, WALLS.size())]
	return BuildingRealizer.COLOURS[role]


func _add_mesh(mesh: Mesh, at: Transform3D, colour: Color, role: String) -> void:
	var shown := MeshInstance3D.new()
	shown.mesh = mesh
	shown.material_override = _material(colour, role)
	shown.transform = at
	add_child(shown)


func _add_solid(mesh: Mesh, at: Transform3D, body: StaticBody3D) -> void:
	var solid := CollisionShape3D.new()
	solid.shape = mesh.create_trimesh_shape()
	solid.transform = at
	body.add_child(solid)


func _add_batch(mesh: Mesh, places: Array, colour: Color, role: String) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = places.size()
	for i in places.size():
		batch.set_instance_transform(i, places[i])
	var shown := MultiMeshInstance3D.new()
	shown.name = "%s_%s" % [role, mesh.get_class()]
	shown.multimesh = batch
	shown.material_override = _material(colour, role)
	if mesh is QuadMesh:
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shown)


## The big shops city-gen gives a footprint and a height but no parts: a plain hall with a sign band.
func _add_plain(building: BuildingFootprint, ground: float, body: StaticBody3D) -> void:
	var at := Transform3D(Basis(), Vector3(0.0, ground, 0.0))
	var hall := _prism(building.polygon, 0.0, building.height)
	_add_mesh(hall, at, WALLS[2], "mass")
	_add_solid(hall, at, body)
	var band: Array[PackedVector2Array] = Geometry2D.offset_polygon(building.polygon, 0.15)
	if not band.is_empty():
		_add_mesh(_prism(band[0], building.height - 1.6, building.height - 0.5), at, SHOP_SIGN, "accent")


static func _prism(outline: PackedVector2Array, low: float, high: float) -> ArrayMesh:
	var line := outline.duplicate()
	if Geometry2D.is_polygon_clockwise(line):
		line.reverse()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corner := func(p: Vector2, y: float) -> Vector3: return Vector3(p.x, y, p.y)
	for i in line.size():
		var a := line[i]
		var b := line[(i + 1) % line.size()]
		tool.set_normal(corner.call((b - a).orthogonal().normalized() , 0.0))
		for p: Vector3 in [corner.call(a, low), corner.call(b, low), corner.call(b, high),
				corner.call(a, low), corner.call(b, high), corner.call(a, high)]:
			tool.add_vertex(p)
	tool.set_normal(Vector3.UP)
	for index in Geometry2D.triangulate_polygon(line):
		tool.add_vertex(corner.call(line[index], high))
	return tool.commit()


func _material(colour: Color, role: String) -> StandardMaterial3D:
	var key := [colour, role == "window"]
	if not _materials.has(key):
		var made := StandardMaterial3D.new()
		made.albedo_color = colour
		made.roughness = 0.12 if role == "window" else 0.9
		made.metallic_specular = 0.8 if role == "window" else 0.3
		made.cull_mode = BaseMaterial3D.CULL_DISABLED if role == "accent" or role == "mass" else BaseMaterial3D.CULL_BACK
		_materials[key] = made
	return _materials[key]
