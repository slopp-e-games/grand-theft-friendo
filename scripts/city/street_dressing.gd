class_name StreetDressing
extends Node3D
## Street lamps along the sidewalks, and trees on the ground nothing stands on. City-gen's own decorations are lamps
## along the plan its roads replaced, so these are placed here. Owns: their meshes, spacing and number.

const LAMP_SPACING := 28.0
const LAMP_HEIGHT := 5.5
const CURB_INSET := 0.45  ## from the curb line to the pole
const TREE_CLEARANCE := 2.5  ## metres of free ground a trunk needs around it
const TREE_SPACING := 5.0
const TREE_TRIES := 1500
const TREES_MOST := 420
const METAL := Color(0.13, 0.14, 0.15)
const LAMP_GLASS := Color(0.95, 0.92, 0.8)
const BARK := Color(0.27, 0.19, 0.13)
const LEAVES := Color(0.18, 0.34, 0.12)


func build(city: CityData, seed_value: int) -> void:
	var lamps: Array[Transform3D] = []
	for strip: SidewalkStrip in city.sidewalks:
		if strip.is_corner or strip.curb_line.size() < 2:
			continue
		var curb := PathLine.new(strip.curb_line)
		var outer := PathLine.new(strip.outer_line)
		var along := LAMP_SPACING / 4.0
		while along < curb.length - 2.0:
			var at := curb.at(along)
			var inward := at.direction_to(outer.at(along / curb.length * outer.length))
			at += inward * CURB_INSET
			# the arm (+X) reaches out over the road
			var turn := atan2(inward.y, -inward.x)
			lamps.append(Transform3D(Basis(Vector3.UP, turn), Vector3(at.x, _sidewalk_top(city, at, strip), at.y)))
			along += LAMP_SPACING
	_batch("LampPoles", _box(Vector3(0.12, LAMP_HEIGHT, 0.12), METAL), lamps, Vector3(0.0, LAMP_HEIGHT / 2.0, 0.0))
	_batch("LampArms", _box(Vector3(1.5, 0.08, 0.08), METAL), lamps, Vector3(0.7, LAMP_HEIGHT, 0.0))
	_batch("LampHeads", _box(Vector3(0.6, 0.12, 0.25), LAMP_GLASS), lamps, Vector3(1.4, LAMP_HEIGHT - 0.06, 0.0))
	_plant(city, seed_value)


func _plant(city: CityData, seed_value: int) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var trunks: Array[Transform3D] = []
	var taken := {}  # one tree to a square of TREE_SPACING
	for attempt in TREE_TRIES:
		var at := city.city_bounds.position + Vector2(random.randf(), random.randf()) * city.city_bounds.size
		var size := Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3.ONE * random.randf_range(0.75, 1.5))
		var square := Vector2i(at / TREE_SPACING)
		if trunks.size() >= TREES_MOST or taken.has(square) or not _is_free(city, at):
			continue
		taken[square] = true
		trunks.append(Transform3D(size, Vector3(at.x, city.get_height_at(at), at.y)))
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.12
	trunk.bottom_radius = 0.18
	trunk.height = 2.4
	trunk.radial_segments = 8
	trunk.material = _paint(BARK)
	_batch("Trunks", trunk, trunks, Vector3(0.0, 1.2, 0.0))
	var crown := SphereMesh.new()
	crown.radius = 1.5
	crown.height = 3.2
	crown.radial_segments = 10
	crown.rings = 6
	crown.material = _paint(LEAVES)
	_batch("Crowns", crown, trunks, Vector3(0.0, 3.5, 0.0))


func _is_free(city: CityData, at: Vector2) -> bool:
	if city.is_on_sidewalk(at) or _is_road(city, at):
		return false
	for i in 8:
		if _is_road(city, at + Vector2.from_angle(i * PI / 4.0) * TREE_CLEARANCE):
			return false
	for building in city.buildings:
		if building.get_bounds().grow(TREE_CLEARANCE).has_point(at):
			return false
	return true


func _is_road(city: CityData, at: Vector2) -> bool:
	var mask := city.road_mask
	var share := (at - city.heightmap_bounds.position) / city.heightmap_bounds.size
	if not Rect2(0.0, 0.0, 1.0, 1.0).has_point(share):
		return true
	return mask.get_pixelv(Vector2i(share * Vector2(mask.get_size() - Vector2i.ONE))).r > 0.0


static func _sidewalk_top(city: CityData, at: Vector2, strip: SidewalkStrip) -> float:
	return city.get_height_at(at) + SidewalkMeshBuilder.ROAD_Y_OFFSET + strip.curb_height


func _batch(called: String, mesh: Mesh, places: Array[Transform3D], offset: Vector3) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = places.size()
	for i in places.size():
		batch.set_instance_transform(i, places[i].translated_local(offset))
	var shown := MultiMeshInstance3D.new()
	shown.name = called
	shown.multimesh = batch
	add_child(shown)


static func _box(size: Vector3, colour: Color) -> BoxMesh:
	var box := BoxMesh.new()
	box.size = size
	box.material = _paint(colour)
	return box


static func _paint(colour: Color) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_color = colour
	made.roughness = 0.9
	return made
