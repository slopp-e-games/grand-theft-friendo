class_name BlockMesher
extends RefCounted
## Collects boxes, quads, bars and ribbons by material and turns them into a few big meshes, cut into tiles so that
## what is out of sight isn't drawn, and one solid body. Owns: the vertex layout that the Decks' shaders read.
##
## UV is in metres along and up the face. COLOR.rgb is the tint, COLOR.a a number for the material (how many windows
## are lit, how strong a light is). UV2 is (kind, seed), whole numbers for the material.


## One material's triangles in one tile.
class Piece:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var kinds := PackedVector2Array()
	var indices := PackedInt32Array()

var tile_m := 40.0  ## how big a tile is
## Where the next shapes go: turn and move this to build something in its own frame.
var at := Transform3D.IDENTITY

var _pieces: Dictionary[Array, Piece] = {}  ## [material name, tile] -> triangles
var _boxes: Array[Array] = []  ## [middle and turn, size], solid
var _faces := PackedVector3Array()  ## solid triangles


## A box between two corners. `skip` leaves faces out: any of "x-", "x+", "y-", "y+", "z-", "z+".
func box(low: Vector3, high: Vector3, material: StringName, tint: Color, kind := Vector2.ZERO, skip: Array = []) -> void:
	var a := low.min(high)
	var b := low.max(high)
	var size := b - a
	if "z+" not in skip:
		quad(Vector3(a.x, a.y, b.z), Vector3(b.x, a.y, b.z), b, Vector3(a.x, b.y, b.z), material, tint, kind, Rect2(0, 0, size.x, size.y))
	if "z-" not in skip:
		quad(Vector3(b.x, a.y, a.z), a, Vector3(a.x, b.y, a.z), Vector3(b.x, b.y, a.z), material, tint, kind, Rect2(0, 0, size.x, size.y))
	if "x+" not in skip:
		quad(Vector3(b.x, a.y, b.z), Vector3(b.x, a.y, a.z), Vector3(b.x, b.y, a.z), b, material, tint, kind, Rect2(0, 0, size.z, size.y))
	if "x-" not in skip:
		quad(a, Vector3(a.x, a.y, b.z), Vector3(a.x, b.y, b.z), Vector3(a.x, b.y, a.z), material, tint, kind, Rect2(0, 0, size.z, size.y))
	if "y+" not in skip:
		quad(Vector3(a.x, b.y, b.z), b, Vector3(b.x, b.y, a.z), Vector3(a.x, b.y, a.z), material, tint, kind, Rect2(0, 0, size.x, size.z))
	if "y-" not in skip:
		quad(a, Vector3(b.x, a.y, a.z), Vector3(b.x, a.y, b.z), Vector3(a.x, a.y, b.z), material, tint, kind, Rect2(0, 0, size.x, size.z))


## A box standing on `foot`, the middle of its underside.
func block(foot: Vector3, size: Vector3, material: StringName, tint: Color, kind := Vector2.ZERO, skip: Array = []) -> void:
	box(foot - Vector3(size.x, 0.0, size.z) / 2.0, foot + Vector3(size.x / 2.0, size.y, size.z / 2.0), material, tint, kind, skip)


## Four corners as seen from the front: bottom left, bottom right, top right, top left. `uv` runs from the top left.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, material: StringName, tint: Color, kind := Vector2.ZERO, uv := Rect2(0, 0, 1, 1)) -> void:
	a = at * a
	b = at * b
	c = at * c
	d = at * d
	var middle := (a + c) / 2.0
	var normal := (b - a).cross(d - a)
	if normal.is_zero_approx():
		normal = (c - b).cross(d - b)
	normal = normal.normalized()
	var piece := _piece(material, middle)
	var first := piece.points.size()
	piece.points.append_array(PackedVector3Array([a, b, c, d]))
	piece.normals.append_array(PackedVector3Array([normal, normal, normal, normal]))
	piece.colors.append_array(PackedColorArray([tint, tint, tint, tint]))
	piece.uvs.append_array(PackedVector2Array([Vector2(uv.position.x, uv.end.y), uv.end, Vector2(uv.end.x, uv.position.y), uv.position]))
	piece.kinds.append_array(PackedVector2Array([kind, kind, kind, kind]))
	piece.indices.append_array(PackedInt32Array([first, first + 3, first + 2, first, first + 2, first + 1]))


## A round bar along `line`: a pipe, a cable, a rail.
func bar(line: PackedVector3Array, radius: float, material: StringName, tint: Color, sides := 6, kind := Vector2.ZERO) -> void:
	var rings: Array[PackedVector3Array] = []
	for i in line.size():
		var way := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		var side := way.cross(Vector3.UP)
		side = side.normalized() if side.length() > 0.01 else Vector3.RIGHT
		var over := side.cross(way)
		var ring := PackedVector3Array()
		for k in sides:
			ring.append(line[i] + (side * cos(k * TAU / sides) + over * sin(k * TAU / sides)) * radius)
		rings.append(ring)
	var along := 0.0
	for i in line.size() - 1:
		var step := line[i].distance_to(line[i + 1])
		for k in sides:
			var next := (k + 1) % sides
			quad(rings[i][next], rings[i][k], rings[i + 1][k], rings[i + 1][next], material, tint, kind, Rect2(k * radius, along, radius, step))
		along += step


## A cable that hangs between two places, `sag` metres down in the middle.
func cable(from: Vector3, to: Vector3, sag: float, radius: float, material: StringName, tint: Color) -> void:
	var line := PackedVector3Array()
	for i in 9:
		var part := i / 8.0
		line.append(from.lerp(to, part) + Vector3.DOWN * sag * 4.0 * part * (1.0 - part))
	bar(line, radius, material, tint, 3)


## An upright column with a top.
func column(foot: Vector3, radius: float, height: float, material: StringName, tint: Color, sides := 20, kind := Vector2.ZERO) -> void:
	var width := TAU * radius / sides
	for k in sides:
		var a := foot + Vector3(cos(k * TAU / sides), 0.0, -sin(k * TAU / sides)) * radius
		var b := foot + Vector3(cos((k + 1) * TAU / sides), 0.0, -sin((k + 1) * TAU / sides)) * radius
		var up := Vector3.UP * height
		quad(a, b, b + up, a + up, material, tint, kind, Rect2(k * width, 0.0, width, height))
		quad(foot + up, a + up, b + up, foot + up, material, tint, kind)


## A level floor over `area` (x and z) with `holes` in it, solid, `thick` metres down from `top`. The sides of the
## holes are closed.
func slab(area: Rect2, holes: Array[Rect2], top: float, thick: float, upper: StringName, upper_tint: Color, under: StringName, under_tint: Color) -> void:
	var xs := [area.position.x, area.end.x]
	var zs := [area.position.y, area.end.y]
	for hole in holes:
		xs.append_array([hole.position.x, hole.end.x])
		zs.append_array([hole.position.y, hole.end.y])
		var low := Vector3(hole.position.x, top - thick, hole.position.y)
		var high := Vector3(hole.end.x, top, hole.end.y)
		_inward_side(low, high, under, under_tint)
	xs.sort()
	zs.sort()
	for i in xs.size() - 1:
		for j in zs.size() - 1:
			var cell := Rect2(xs[i], zs[j], xs[i + 1] - xs[i], zs[j + 1] - zs[j])
			if cell.size.x < 0.01 or cell.size.y < 0.01 or holes.any(func(hole: Rect2) -> bool: return hole.has_point(cell.get_center())):
				continue
			var low := Vector3(cell.position.x, top - thick, cell.position.y)
			var high := Vector3(cell.end.x, top, cell.end.y)
			box(low, high, upper, upper_tint, Vector2.ZERO, ["x-", "x+", "z-", "z+", "y-"])
			box(low, high, under, under_tint, Vector2.ZERO, ["x-", "x+", "z-", "z+", "y+"])
			solid(low, high)


## The four sides of a hole, facing into it.
func _inward_side(low: Vector3, high: Vector3, material: StringName, tint: Color) -> void:
	var size := high - low
	var corners := [Vector3(low.x, low.y, low.z), Vector3(high.x, low.y, low.z), Vector3(high.x, low.y, high.z), Vector3(low.x, low.y, high.z)]
	for i in 4:
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i + 1) % 4]
		var up := Vector3.UP * size.y
		quad(a, b, b + up, a + up, material, tint, Vector2.ZERO, Rect2(0, 0, a.distance_to(b), size.y))


## Makes a box solid without drawing it.
func solid(low: Vector3, high: Vector3) -> void:
	_boxes.append([at * Transform3D(Basis(), (low + high) / 2.0), (high - low).abs()])


## Draws a box and makes it solid.
func solid_box(low: Vector3, high: Vector3, material: StringName, tint: Color, kind := Vector2.ZERO, skip: Array = []) -> void:
	box(low, high, material, tint, kind, skip)
	solid(low, high)


## Makes a quad solid without drawing it, from both sides.
func solid_quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_faces.append_array(PackedVector3Array([at * a, at * b, at * c, at * a, at * c, at * d]))


## The meshes under `parent`, with `materials` by name, and the solid body. Call once.
func build(parent: Node3D, materials: Callable, no_shadow: Array[StringName] = []) -> StaticBody3D:
	for key in _pieces:
		var piece := _pieces[key]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = piece.points
		arrays[Mesh.ARRAY_NORMAL] = piece.normals
		arrays[Mesh.ARRAY_COLOR] = piece.colors
		arrays[Mesh.ARRAY_TEX_UV] = piece.uvs
		arrays[Mesh.ARRAY_TEX_UV2] = piece.kinds
		arrays[Mesh.ARRAY_INDEX] = piece.indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, materials.call(key[0]))
		var shown := MeshInstance3D.new()
		shown.name = "%s_%d_%d_%d" % [key[0], key[1].x, key[1].y, key[1].z]  # concrete_0_-1_2
		shown.mesh = mesh
		if key[0] in no_shadow:
			shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(shown)
	return _build_solid(parent)


## A number that differs when any corner does.
func fingerprint() -> int:
	return hash(_pieces.values().map(func(piece: Piece) -> int: return hash(piece.points)))


## One body with every solid shape.
func _build_solid(parent: Node3D) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "Solid"
	for entry in _boxes:
		var shape := BoxShape3D.new()
		shape.size = (entry[1] as Vector3).max(Vector3.ONE * 0.02)
		var holder := CollisionShape3D.new()
		holder.shape = shape
		holder.transform = entry[0]
		body.add_child(holder)
	if not _faces.is_empty():
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(_faces)
		var holder := CollisionShape3D.new()
		holder.shape = shape
		body.add_child(holder)
	parent.add_child(body)
	return body


## The triangles of a material in the tile that holds `place`; what is under the deck has tiles of its own.
func _piece(material: StringName, place: Vector3) -> Piece:
	var tile := Vector3i(floori(place.x / tile_m), 0 if place.y < DecksPlan.DECK - DecksPlan.DECK_THICK else 1, floori(place.z / tile_m))
	return _pieces.get_or_add([material, tile], Piece.new())
