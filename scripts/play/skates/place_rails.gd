class_name PlaceRails
extends Node3D
## What there is to grind in the places one can play in, worked out from the places' own plans. Owns: which of their
## edges and rails count. In the Decks nothing is drawn, as all of it is there already; the city gets handrails along
## some of its curbs.

## A deck road's wall: how far its middle is from the road's edge, and its height.
const WALL_IN := 0.15
const WALL_UP := 1.0
## The city's handrails.
const CURB_IN := 0.3
const HANDRAIL_UP := 0.95
const HANDRAIL_LEAST := 16.0  ## metres of straight curb that one needs
const HANDRAIL_EVERY := 3  ## one curb in so many has one
const STEEL := Color(0.55, 0.57, 0.6)


## Lays the rails of a place that stands.
func lay(place: PlayPlace) -> void:
	if place is DecksBlock:
		_decks()
	elif place is FriendoCity:
		_city((place as FriendoCity).city)


## A line that something is already drawn along.
func _line(points: PackedVector3Array) -> void:
	add_child(RailLine.through(points, 0.0))


## The deck's edges and handrails, the old street's pipes, the spiral's walls and the fast road's.
func _decks() -> void:
	var opening := DecksPlan.OPENING
	var up := Vector3.UP * (DecksPlan.DECK + DecksPlan.CURB + 1.1)
	var corners: Array[Vector3] = [Vector3(opening.position.x, 0, opening.position.y), Vector3(opening.end.x, 0, opening.position.y),
			Vector3(opening.end.x, 0, opening.end.y), Vector3(opening.position.x, 0, opening.end.y)]
	for i in 4:
		_line(PackedVector3Array([corners[i] + up, corners[(i + 1) % 4] + up]))
	var hole := DecksPlan.COIL_HOLE
	up = Vector3.UP * (DecksPlan.DECK + 1.1)
	for ends: Array in [[Vector2(-7.6, hole.end.y), Vector2(hole.position.x, hole.end.y)], [Vector2(7.6, hole.end.y), Vector2(hole.end.x, hole.end.y)],
			[hole.position, Vector2(hole.position.x, hole.end.y)], [Vector2(hole.end.x, hole.position.y), hole.end], [hole.position, Vector2(hole.end.x, hole.position.y)]]:
		_line(PackedVector3Array([Vector3(ends[0].x, 0, ends[0].y) + up, Vector3(ends[1].x, 0, ends[1].y) + up]))
	for pipe in DecksPlan.pipes() + DecksPlan.climbing_pipes():
		_line(pipe)
	var coil := DecksPlan.coil_line()
	var steps := coil.size() - 1
	_wall(coil, -(DecksPlan.COIL_WIDTH / 2.0 - WALL_IN), func(_point: int) -> bool: return false)
	_wall(coil, DecksPlan.COIL_WIDTH / 2.0 - WALL_IN, func(point: int) -> bool:
		var turns := DecksPlan.COIL_TURNS * point / steps
		return absf(turns - 2.0 * roundf(turns / 2.0)) < 0.09)
	var fast := DecksPlan.fast_line()
	var aside := DecksPlan.FAST_WIDTH / 2.0 - WALL_IN
	# The wall on the left is open where the spiral comes in, on the right where the stairs do.
	for way: Array in [[-aside, DecksPlan.COIL.x, 7.0], [aside, DecksPlan.FAST_STAIR.x, 2.4]]:
		var fine := _finer(DeckRoad.beside(fast, way[0]), 2.0)
		_split(fine, func(point: int) -> bool: return fine[point].z < -40.0 and absf(fine[point].x - way[1]) < way[2])


## The top of the wall that runs `aside` of a road's middle, but for where `is_open` says there is none.
func _wall(line: PackedVector3Array, aside: float, is_open: Callable) -> void:
	_split(DeckRoad.beside(line, aside), is_open)


## A rail along the wall over each stretch of `line` that isn't open.
func _split(line: PackedVector3Array, is_open: Callable) -> void:
	var stretch := PackedVector3Array()
	for i in line.size() + 1:
		if i < line.size() and not is_open.call(i):
			stretch.append(line[i] + Vector3.UP * WALL_UP)
			continue
		if stretch.size() > 1:
			_line(stretch)
		stretch = PackedVector3Array()


## The same line with a point at least every `most` metres.
static func _finer(line: PackedVector3Array, most: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in line.size() - 1:
		var pieces := ceili(line[i].distance_to(line[i + 1]) / most)
		for k in pieces:
			out.append(line[i].lerp(line[i + 1], float(k) / pieces))
	out.append(line[-1])
	return out


## Handrails along every third long curb, drawn, on posts.
func _city(city: CityData) -> void:
	var posts: Array[Transform3D] = []
	var count := 0
	for strip: SidewalkStrip in city.sidewalks:
		if strip.is_corner or strip.curb_line.size() < 2 or strip.outer_line.size() < 2:
			continue
		var curb := PathLine.new(strip.curb_line)
		if curb.length < HANDRAIL_LEAST:
			continue
		count += 1
		if count % HANDRAIL_EVERY != 0:
			continue
		var outer := PathLine.new(strip.outer_line)
		var points := PackedVector3Array()
		var along := 3.0
		while along <= curb.length - 3.0:
			var at := curb.at(along)
			at += at.direction_to(outer.at(along / curb.length * outer.length)) * CURB_IN
			var ground := city.get_height_at(at) + SidewalkMeshBuilder.ROAD_Y_OFFSET + strip.curb_height
			points.append(Vector3(at.x, ground + HANDRAIL_UP, at.y))
			posts.append(Transform3D(Basis(), Vector3(at.x, ground + HANDRAIL_UP * 0.5 - 0.05, at.y)))
			along += 2.0
		if points.size() > 1:
			add_child(RailLine.through(points, 0.035, STEEL))
	_posts(posts)


## The posts under the city's handrails, in one draw.
func _posts(places: Array[Transform3D]) -> void:
	var post := BoxMesh.new()
	post.size = Vector3(0.045, HANDRAIL_UP, 0.045)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = STEEL
	paint.metallic = 0.6
	paint.roughness = 0.4
	post.material = paint
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = post
	batch.instance_count = places.size()
	for i in places.size():
		batch.set_instance_transform(i, places[i])
	var drawn := MultiMeshInstance3D.new()
	drawn.multimesh = batch
	add_child(drawn)
