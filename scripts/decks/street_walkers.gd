class_name StreetWalkers
extends Node3D
## The Decks' crowd: the MakeHuman people, some with a lit umbrella or pack, walking straight stretches or standing
## about, a handful of draw calls for all of them. The toolkit's `BipedCrowd` bakes their moves and holds them;
## `street_walker.gdshader` moves them along, so no script runs for a person. Owns: what they are made of, and
## which stretches they walk. They don't step aside, for the player or for each other.

const PEOPLE_DIR := "res://assets/models/people/"
const SHADER := preload("res://scripts/decks/shaders/street_walker.gdshader")
const LEFT_OUT: Array[String] = ["teeth", "tongue"]  ## parts nobody sees in a crowd
const CLOTH_PIXELS := 512
const GEAR_GLOW: Array[Color] = [Color(0.1, 0.8, 1.0), Color(1.0, 0.16, 0.42), Color(1.0, 0.55, 0.15)]

var walking := 0  ## how many there are

var _crowd := BipedCrowd.new()
var _random := RandomNumberGenerator.new()
var _types: Array[StringName] = []
var _people: Array[Dictionary] = []  ## {type, at, move, start, pace, length}
var _materials: Array[ShaderMaterial] = []
var _walk_speed := 1.2


## Makes the kinds of people. In the tree, at load time.
func prepare(noise: Texture2D, seed_value: int) -> void:
	_random.seed = seed_value
	add_child(_crowd)
	var moves := PersonMoves.moves()
	var look := 0
	for file in ResourceLoader.list_directory(PEOPLE_DIR):
		if not file.ends_with(".glb"):
			continue
		var model: Node3D = (load(PEOPLE_DIR + file) as PackedScene).instantiate()
		var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
		_walk_speed = PersonMoves.new(skeleton).walk_speed
		var cloth := _cloth_of(model)
		for gear in ["", "umbrella" if look % 2 == 0 else "pack"]:
			var type := StringName(file.get_basename() + gear)
			_crowd.add_type(type, _one_mesh(model, skeleton, gear, GEAR_GLOW[look % GEAR_GLOW.size()]), moves)
			_types.append(type)
			var holder: MultiMeshInstance3D = _crowd.get_child(-1)
			holder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # the only light with shadows is the sky's
			var material: ShaderMaterial = holder.material_override
			material.shader = SHADER
			material.set_shader_parameter(&"cloth", cloth)
			material.set_shader_parameter(&"noise_map", noise)
			material.set_shader_parameter(&"walk_speed", _walk_speed)
			_materials.append(material)
		model.free()
		look += 1


## `count` people who walk between two places, `spread` metres to either side, half of them each way.
func add_stretch(from: Vector3, to: Vector3, count: int, spread: float) -> void:
	for i in count:
		var back := i % 2 == 1
		var a := to if back else from
		var b := from if back else to
		var way := a.direction_to(b)
		var side := way.cross(Vector3.UP) * _random.randf_range(0.05, 1.0) * spread
		_people.append({"at": StreetKit.frame(a + side, way), "move": PersonMoves.WALK, "start": fposmod((i + _random.randf_range(0.0, 0.8)) / count, 1.0),
				"pace": _random.randf_range(0.85, 1.25), "length": a.distance_to(b)})


## Somebody standing at `foot`, looking `toward`.
func add_standing(foot: Vector3, toward: Vector3) -> void:
	_people.append({"at": StreetKit.frame(foot, toward), "move": PersonMoves.IDLE, "start": 0.0, "pace": _random.randf_range(0.8, 1.1), "length": 0.0})


## Puts everybody in the crowd. After the last `add_`.
func finish() -> void:
	if _types.is_empty():
		return
	var rows: Dictionary[StringName, Array] = {}
	for i in _people.size():
		var person := _people[i]
		# one in three carries something; nobody stands about with an umbrella
		var plain: bool = _random.randf() < 0.66 or person["length"] == 0.0
		var type: StringName = _types[(_random.randi() % (_types.size() / 2)) * 2 + (0 if plain else 1)]
		var size := _random.randf_range(0.94, 1.06)
		var phase := _random.randf()
		_crowd.add(type, (person["at"] as Transform3D) * Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO), person["move"], phase)
		var move := 0 if person["move"] == PersonMoves.WALK else 1
		(rows.get_or_add(type, []) as Array).append(Color(phase, move + person["start"] * 0.999, person["pace"], person["length"] / size))
	for i in _types.size():
		var holder: MultiMeshInstance3D = _holder_of(i)
		var multimesh := holder.multimesh
		var mine: Array = rows.get(_types[i], [])
		var box := AABB()
		for k in mine.size():
			multimesh.set_instance_custom_data(k, mine[k])
			var at := multimesh.get_instance_transform(k)
			for far: float in [0.0, mine[k].a]:
				var spot := at * Vector3(0, 1, far)
				box = AABB(spot, Vector3.ZERO) if box == AABB() else box.expand(spot)
		holder.custom_aabb = box.grow(1.5)
	walking = _people.size()


## Everybody goes where they are at this moment of the clock.
func set_clock(seconds: float) -> void:
	for material in _materials:
		var crowd_time: Variant = material.get_shader_parameter(&"crowd_time")  # null until the crowd's first frame
		material.set_shader_parameter(&"clock_offset", seconds - (0.0 if crowd_time == null else crowd_time))


## The holder of a type; `BipedCrowd` adds them in order.
func _holder_of(index: int) -> MultiMeshInstance3D:
	return _crowd.find_children("*", "MultiMeshInstance3D", false, false)[index]


## A person as one mesh on their skeleton, colours and kinds in the vertices, as a scene for `BipedCrowd`.
func _one_mesh(model: Node3D, skeleton: Skeleton3D, gear: String, glow: Color) -> PackedScene:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var indices := PackedInt32Array()
	var skin: Skin
	for part in MeshNodeUtils.find_mesh_instances(model):
		if LEFT_OUT.any(func(word: String) -> bool: return word in part.name):
			continue
		skin = part.skin
		var from := part.mesh.surface_get_arrays(0)
		var first := points.size()
		var count := (from[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var material := part.mesh.surface_get_material(0) as BaseMaterial3D
		var color := material.albedo_color.srgb_to_linear()
		color.a = 0.5 if "shoes" in part.name else (0.25 if "suit" in part.name else 0.0)
		if "low-poly" in part.name:
			color = Color(0.03, 0.02, 0.015, 0.0)  # eyes, seen from a few metres
		points.append_array(from[Mesh.ARRAY_VERTEX])
		normals.append_array(from[Mesh.ARRAY_NORMAL])
		for i in count:
			colors.append(color)
		uvs.append_array(from[Mesh.ARRAY_TEX_UV] if from[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array(range(count).map(func(_i: int) -> Vector2: return Vector2.ZERO)))
		var each := (from[Mesh.ARRAY_BONES] as PackedInt32Array).size() / count
		for i in count:
			for k in 4:
				bones.append(from[Mesh.ARRAY_BONES][i * each + k])
				weights.append(from[Mesh.ARRAY_WEIGHTS][i * each + k])
		for index: int in from[Mesh.ARRAY_INDEX]:
			indices.append(first + index)
	if gear != "":
		var made := _gear_mesh(gear, glow)
		var bone := _bind_of(skin, skeleton, "spine_03")
		var first := points.size()
		points.append_array(made[Mesh.ARRAY_VERTEX])
		normals.append_array(made[Mesh.ARRAY_NORMAL])
		colors.append_array(made[Mesh.ARRAY_COLOR])
		uvs.append_array(made[Mesh.ARRAY_TEX_UV])
		for i in (made[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
			bones.append_array(PackedInt32Array([bone, 0, 0, 0]))
			weights.append_array(PackedFloat32Array([1.0, 0.0, 0.0, 0.0]))
		for index: int in made[Mesh.ARRAY_INDEX]:
			indices.append(first + index)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	arrays[Mesh.ARRAY_INDEX] = indices
	arrays[Mesh.ARRAY_INDEX] = _thinned(arrays)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var top := Node3D.new()
	var rig: Skeleton3D = skeleton.duplicate()
	for child in rig.get_children():
		child.free()
	top.add_child(rig)
	rig.owner = top
	var shown := MeshInstance3D.new()
	shown.mesh = mesh
	shown.skin = skin
	rig.add_child(shown)
	shown.owner = top
	shown.skeleton = NodePath("..")
	var packed := PackedScene.new()
	packed.pack(top)
	top.free()
	return packed


## The mesh's triangles with about half of them left out where it shows least: a crowd can't switch by distance.
static func _thinned(arrays: Array) -> PackedInt32Array:
	var whole: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var importer := ImporterMesh.new()
	importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	importer.generate_lods(25.0, 60.0, [])
	for level in importer.get_surface_lod_count(0):
		var less := importer.get_surface_lod_indices(0, level)
		if less.size() < whole.size() * 0.6:
			return less if less.size() > whole.size() * 0.25 else whole
	return whole


## An umbrella with a lit rim, or a pack with a lit strip, where a person facing +Z carries it.
func _gear_mesh(gear: String, glow: Color) -> Array:
	var m := BlockMesher.new()
	m.tile_m = 1000.0
	glow = Color(glow, 0.75)
	if gear == "umbrella":
		var sides := 10
		var rim := func(k: int, radius: float, high: float) -> Vector3: return Vector3(-0.12 + cos(k * TAU / sides) * radius, high, 0.12 + sin(k * TAU / sides) * radius)
		var tint := Color(0.03, 0.035, 0.045, 0.0)
		for k in sides:
			m.quad(rim.call(k, 0.62, 1.98), rim.call(k + 1, 0.62, 1.98), rim.call(k + 1, 0.33, 2.15), rim.call(k, 0.33, 2.15), &"gear", tint)
			m.quad(rim.call(k, 0.33, 2.15), rim.call(k + 1, 0.33, 2.15), rim.call(k + 1, 0.0, 2.21), rim.call(k, 0.0, 2.21), &"gear", tint)
			m.bar(PackedVector3Array([rim.call(k, 0.62, 1.98), rim.call(k + 1, 0.62, 1.98)]), 0.013, &"gear", glow, 3)
		m.bar(PackedVector3Array([Vector3(-0.12, 1.1, 0.12), Vector3(-0.12, 2.2, 0.12)]), 0.012, &"gear", tint, 4)
	else:
		m.box(Vector3(-0.17, 0.98, -0.32), Vector3(0.17, 1.45, -0.1), &"gear", Color(0.035, 0.035, 0.04, 0.0))
		m.box(Vector3(-0.13, 1.32, -0.336), Vector3(0.13, 1.36, -0.32), &"gear", glow)
	var holder := Node3D.new()
	m.build(holder, func(_material: StringName) -> Material: return null).free()
	var arrays := (holder.get_child(0) as MeshInstance3D).mesh.surface_get_arrays(0)
	holder.free()
	return arrays


## Which of the skin's binds is this bone's.
static func _bind_of(skin: Skin, skeleton: Skeleton3D, bone: String) -> int:
	for bind in skin.get_bind_count():
		var name := skin.get_bind_name(bind)
		if name == bone or name == &"" and skin.get_bind_bone(bind) == skeleton.find_bone(bone):
			return bind
	return 0


## A person's clothes and shoes as the two pictures of one texture.
static func _cloth_of(model: Node3D) -> Texture2DArray:
	var images: Array[Image] = [null, null]
	for part in MeshNodeUtils.find_mesh_instances(model):
		var slot := 1 if "shoes" in part.name else (0 if "suit" in part.name else -1)
		if slot < 0:
			continue
		var image := (part.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture.get_image()
		if image.is_compressed():
			image.decompress()
		image.clear_mipmaps()
		image.convert(Image.FORMAT_RGBA8)
		image.resize(CLOTH_PIXELS, CLOTH_PIXELS)
		image.generate_mipmaps()
		images[slot] = image
	var out := Texture2DArray.new()
	out.create_from_images(images)
	return out
