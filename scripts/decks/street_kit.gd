class_name StreetKit
extends RefCounted
## What the Decks' streets are furnished with, on either level: shop fronts, stalls, signs, flats over the shops,
## stairs, rails, and the lamps that light them. Every piece is built in the mesher's frame, standing on y = 0 with
## the street toward +Z. Owns: their shapes, and the list of lamps.

const SHOP_HIGH := 4.0
const FLOOR := 3.1
const FLAT_WIDE := 2.7  ## metres of wall to a window; lots are whole numbers of these
const PLASTER: Array[Color] = [Color(0.36, 0.27, 0.2), Color(0.3, 0.3, 0.29), Color(0.42, 0.34, 0.25), Color(0.25, 0.29, 0.3),
	Color(0.4, 0.25, 0.19), Color(0.33, 0.31, 0.24)]
## Layers of city-gen's `FacadeAtlas` that the old walls use.
const OLD_WALLS: Array[StringName] = [&"brick_red", &"stucco", &"stucco", &"cmu_block", &"glazed_tile", &"brick_tan", &"concrete_panel"]
const AWNINGS: Array[Color] = [Color(0.34, 0.05, 0.05), Color(0.04, 0.16, 0.18), Color(0.34, 0.2, 0.05), Color(0.14, 0.14, 0.15), Color(0.09, 0.17, 0.09)]
const DARK := Color(0.05, 0.05, 0.055, 0.6)
const STEEL := Color(0.17, 0.165, 0.16, 0.6)
const CONCRETE := Color(0.24, 0.235, 0.225, 0.15)

var mesher: BlockMesher
var random := RandomNumberGenerator.new()
var lamps: Array[Dictionary] = []  ## {at, colour, energy, reach}

var _signs_hung := 0


## Builds into `into`, the same way for the same seed.
func _init(into: BlockMesher, seed_value: int) -> void:
	mesher = into
	random.seed = seed_value


## A frame on the ground: `foot` in the world, facing `toward`.
static func frame(foot: Vector3, toward: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP.cross(toward).normalized(), Vector3.UP, toward.normalized()), foot)


## A light that isn't drawn, `place` in the mesher's frame.
func lamp(place: Vector3, colour: Color, energy: float, reach: float) -> void:
	lamps.append({"at": mesher.at * place, "colour": colour, "energy": energy, "reach": reach})


## One of `from`.
func pick(from: Array) -> Variant:
	return from[random.randi() % from.size()]


## A lit sign with its middle at `middle`, `size` across and high. Along the wall it faces the street; `across` makes
## it stick out over the street and be read from both ways.
func sign_board(middle: Vector3, size: Vector2, across := false, strength := 1.0, shine := true) -> void:
	var tall := size.y > size.x
	# one after the other in steps that miss none, so that neighbours differ
	_signs_hung += 1
	var index := posmod(_signs_hung * (5 if tall else 11), SignSheet.TALL if tall else SignSheet.WIDE)
	var part := SignSheet.place(index, tall)
	var tint := Color(1, 1, 1, strength)
	var kind := Vector2(0.0, float(random.randi() % 90 + 1) if random.randf() < 0.08 else 0.0)
	var half := Vector3(size.x, size.y, 0.0) / 2.0
	var thick := 0.13
	if across:
		half = Vector3(0.0, size.y, size.x) / 2.0
		mesher.box(middle - half - Vector3(thick, 0, 0), middle + half + Vector3(thick, 0, 0), &"metal", DARK)
		var out := thick + 0.012
		var a := middle + Vector3(out, -half.y, half.z)
		mesher.quad(a, a - Vector3(0, 0, size.x), a + Vector3(0, size.y, -size.x), a + Vector3(0, size.y, 0), &"sign", tint, kind, part)
		a = middle + Vector3(-out, -half.y, -half.z)
		mesher.quad(a, a + Vector3(0, 0, size.x), a + Vector3(0, size.y, size.x), a + Vector3(0, size.y, 0), &"sign", tint, kind, part)
	else:
		mesher.box(middle - half - Vector3(0, 0, thick), middle + half + Vector3(0, 0, thick), &"metal", DARK)
		var a := middle + Vector3(-half.x, -half.y, thick + 0.012)
		mesher.quad(a, a + Vector3(size.x, 0, 0), a + Vector3(size.x, size.y, 0), a + Vector3(0, size.y, 0), &"sign", tint, kind, part)
	if shine:
		var toward := Vector3.ZERO if across else Vector3(0, -0.2, 0.9)
		lamp(middle + toward, SignSheet.colour(index, tall), 1.1 * strength * clampf(size.x * size.y / 3.0, 0.5, 2.0), 6.5)


## An open shop `wide` metres across: lit goods inside, an awning, a sign over it.
func shop(wide: float) -> void:
	var tone: Color = pick([DecksPlan.AMBER, DecksPlan.AMBER, DecksPlan.WARM, DecksPlan.WARM, DecksPlan.WARM, DecksPlan.CYAN, DecksPlan.MAGENTA])
	var half := wide / 2.0
	var deep := 3.0
	var open := SHOP_HIGH - 0.7
	var inside := Color(tone.lerp(Color.WHITE, 0.1), 0.022)
	mesher.box(Vector3(-half, 0, -deep - 0.1), Vector3(half, open, -deep), &"light", inside, Vector2.ZERO, ["x-", "x+", "y-", "y+", "z-"])
	mesher.box(Vector3(-half, open, -deep), Vector3(half, SHOP_HIGH, 0.0), &"concrete", Color(0.2, 0.19, 0.17, 0.2))
	mesher.box(Vector3(-half, 0, -deep), Vector3(half, 0.02, 0), &"concrete", Color(0.17, 0.15, 0.13, 0.7), Vector2.ZERO, ["x-", "x+", "y-", "z-"])
	for x: float in [-half, half]:
		mesher.box(Vector3(x - 0.14, 0, -deep), Vector3(x + 0.14, SHOP_HIGH, 0.12), &"concrete", Color(0.13, 0.12, 0.115, 0.2))
	# shelves with goods in rows, dark against the light
	var x := -half + 0.55
	while x < half - 0.5:
		var rows := random.randi_range(2, 6)
		var tint := Color(random.randf_range(0.04, 0.2), random.randf_range(0.04, 0.17), random.randf_range(0.04, 0.15), 0.4)
		for side: float in [-0.38, 0.36]:
			mesher.box(Vector3(x + side, 0, -deep + 0.05), Vector3(x + side + 0.03, rows * 0.45, -deep + 0.5), &"cloth", tint)
		for row in rows:
			mesher.box(Vector3(x - 0.38, row * 0.45, -deep + 0.05), Vector3(x + 0.38, row * 0.45 + 0.03, -deep + 0.5), &"cloth", tint)
			var kind := Color.from_hsv(random.randf(), random.randf_range(0.3, 0.9), random.randf_range(0.2, 0.7), 0.6)
			for k in 4:
				if random.randf() < 0.85:
					mesher.block(Vector3(x - 0.27 + k * 0.18, row * 0.45 + 0.03, -deep + 0.3), Vector3(0.13, random.randf_range(0.14, 0.33), 0.2), &"cloth", kind * random.randf_range(0.7, 1.2), Vector2.ZERO, ["y-", "z-"])
		mesher.box(Vector3(x - 0.36, rows * 0.45 - 0.04, -deep + 0.5), Vector3(x + 0.36, rows * 0.45, -deep + 0.53), &"light", Color(tone, 0.12))
		x += 0.82
	var counter := random.randf_range(-0.3, 0.1) * wide
	mesher.solid_box(Vector3(counter - wide * 0.25, 0, -0.95), Vector3(counter + wide * 0.25, 1.0, -0.3), &"cloth", Color(0.2, 0.15, 0.11, 0.5))
	_goods(Rect2(counter - wide * 0.23, -0.85, wide * 0.46, 0.45), 1.0)
	mesher.box(Vector3(-half * 0.7, open - 0.1, -1.6), Vector3(half * 0.7, open - 0.03, -1.45), &"light", Color(tone, 0.6))
	mesher.solid(Vector3(-half, 0, -deep - 0.3), Vector3(half, SHOP_HIGH, -1.1))
	_awning(wide - 0.2)
	sign_board(Vector3(random.randf_range(-0.05, 0.05) * wide, SHOP_HIGH + 0.75, 0.55), Vector2(minf(wide * 0.82, 5.2), minf(wide * 0.82, 5.2) / 4.0), false, random.randf_range(0.8, 1.15))
	lamp(Vector3(0, 2.7, 0.35), tone, 1.5, 6.0)


## A shop that is closed: a shutter, a lamp over it.
func shutter(wide: float) -> void:
	var half := wide / 2.0
	mesher.box(Vector3(-half, 0, -0.35), Vector3(half, SHOP_HIGH, -0.3), &"facade", Color(0.26, 0.27, 0.28, 0.0), Vector2(8.0 * (FacadeAtlas.index_of(&"rollup_door") + 1) + 5.0, 1.0))
	mesher.box(Vector3(-half, SHOP_HIGH - 0.5, -0.35), Vector3(half, SHOP_HIGH, 0.05), &"concrete", Color(0.17, 0.16, 0.15, 0.2))
	for x: float in [-half, half]:
		mesher.box(Vector3(x - 0.18, 0, -0.35), Vector3(x + 0.18, SHOP_HIGH, 0.08), &"concrete", Color(0.17, 0.16, 0.15, 0.2))
	mesher.solid(Vector3(-half, 0, -1.0), Vector3(half, SHOP_HIGH, -0.3))
	mesher.box(Vector3(-0.35, SHOP_HIGH - 0.62, 0.05), Vector3(0.35, SHOP_HIGH - 0.54, 0.22), &"light", Color(DecksPlan.AMBER, 0.5))
	lamp(Vector3(0, SHOP_HIGH - 0.9, 0.5), DecksPlan.AMBER, 0.9, 5.0)


## Cloth over a shop front, sloping to the street, with a drop edge.
func _awning(wide: float) -> void:
	var tint: Color = pick(AWNINGS)
	tint.a = 0.35
	var out := random.randf_range(1.0, 1.7)
	var half := wide / 2.0
	var top := SHOP_HIGH - 0.1
	var low := top - 0.7
	mesher.quad(Vector3(-half, low, out), Vector3(half, low, out), Vector3(half, top, 0.05), Vector3(-half, top, 0.05), &"cloth", tint)
	mesher.quad(Vector3(half, low - 0.03, out), Vector3(-half, low - 0.03, out), Vector3(-half, top - 0.03, 0.05), Vector3(half, top - 0.03, 0.05), &"cloth", tint)
	mesher.box(Vector3(-half, low - 0.28, out - 0.02), Vector3(half, low, out), &"cloth", tint * Color(1.2, 1.2, 1.2, 1.0))
	mesher.box(Vector3(-half + 0.1, low - 0.1, out - 0.1), Vector3(half - 0.1, low - 0.06, out - 0.05), &"light", Color(DecksPlan.WARM, 0.18))


## Floors of flats over a shop, up to the deck, with what people hang on their walls.
func flats(wide: float, floors: int) -> void:
	var half := wide / 2.0
	var tint: Color = pick(PLASTER)
	tint.a = 0.5
	var layer := FacadeAtlas.index_of(pick(OLD_WALLS))
	var back := random.randf_range(0.0, 0.35)
	mesher.box(Vector3(-half, SHOP_HIGH, -1.0), Vector3(half, SHOP_HIGH + FLOOR * floors, -back), &"facade", tint, Vector2(8.0 * (layer + 1) + 4.0, random.randi() % 90), ["y-", "y+", "z-"])
	mesher.box(Vector3(-half, SHOP_HIGH - 0.12, -0.4), Vector3(half, SHOP_HIGH + 0.12, 0.16), &"concrete", Color(0.2, 0.19, 0.18, 0.2))
	mesher.solid(Vector3(-half, SHOP_HIGH - 0.1, -1.2), Vector3(half, SHOP_HIGH + FLOOR * floors, -back))
	for storey in floors:
		var y := SHOP_HIGH + storey * FLOOR
		if storey > 0 and random.randf() < 0.45:
			_balcony(half - 0.3, y)
		for column in int(wide / FLAT_WIDE):
			var x := -half + (column + 0.5) * FLAT_WIDE
			if random.randf() < 0.4:
				# an air conditioner under the window, with its drip pipe
				var beside := x + random.randf_range(-0.5, 0.5)
				mesher.box(Vector3(beside - 0.42, y + 0.05, -back), Vector3(beside + 0.42, y + 0.62, 0.42), &"metal", Color(0.3, 0.3, 0.29, 0.4))
				mesher.box(Vector3(beside - 0.33, y + 0.12, 0.42), Vector3(beside + 0.33, y + 0.55, 0.43), &"metal", Color(0.08, 0.08, 0.08, 0.3))
			if random.randf() < 0.12:
				mesher.box(Vector3(x - 0.7, y + 1.0, 0.6), Vector3(x + 0.7, y + 1.7, 0.62), &"cloth", Color(random.randf_range(0.1, 0.5), 0.2, random.randf_range(0.1, 0.4), 0.1))
	for pipe in 2:
		var x := half - 0.2 - pipe * random.randf_range(0.2, 0.5)
		mesher.bar(PackedVector3Array([Vector3(x, SHOP_HIGH, 0.1), Vector3(x, SHOP_HIGH + FLOOR * floors, 0.1)]), random.randf_range(0.05, 0.1), &"metal", Color(0.22, 0.17, 0.13, 0.4), 6)
	if random.randf() < 0.7:
		var high := random.randf_range(3.6, 6.0)
		sign_board(Vector3(random.randf_range(-half + 0.5, half - 0.5), random.randf_range(5.6 + high / 2.0, 11.6 - high / 2.0) if high < 5.8 else 8.6, 1.15), Vector2(high / 4.0, high), true, random.randf_range(0.7, 1.1))


## A narrow balcony along a flat, with bars.
func _balcony(half: float, y: float) -> void:
	mesher.box(Vector3(-half, y - 0.12, -0.3), Vector3(half, y, 1.05), &"concrete", Color(0.17, 0.16, 0.15, 0.2))
	mesher.box(Vector3(-half, y + 0.95, 1.0), Vector3(half, y + 1.0, 1.05), &"metal", STEEL)
	var x := -half
	while x <= half:
		mesher.box(Vector3(x - 0.015, y, 1.01), Vector3(x + 0.015, y + 0.95, 1.04), &"metal", STEEL, Vector2.ZERO, ["y-", "y+"])
		x += 0.3
	for k in 2:
		mesher.block(Vector3(random.randf_range(-half + 0.4, half - 0.4), y, 0.5), Vector3(random.randf_range(0.3, 0.8), random.randf_range(0.3, 1.1), 0.4), &"cloth", Color(random.randf_range(0.08, 0.3), random.randf_range(0.1, 0.25), 0.12, 0.3))


## A food stall with a lit roof, `wide` metres along the street.
func stall(wide: float) -> void:
	var tone: Color = pick([DecksPlan.AMBER, DecksPlan.AMBER, DecksPlan.WARM, DecksPlan.MAGENTA, DecksPlan.CYAN])
	var half := wide / 2.0
	var roof: Color = pick(AWNINGS)
	roof.a = 0.4
	for x: float in [-half, half]:
		for z: float in [-0.75, 0.75]:
			mesher.box(Vector3(x - 0.035, 0, z - 0.035), Vector3(x + 0.035, 2.5, z + 0.035), &"metal", STEEL)
	mesher.box(Vector3(-half - 0.3, 2.5, -1.05), Vector3(half + 0.3, 2.62, 1.05), &"cloth", roof)
	mesher.box(Vector3(-half - 0.3, 2.28, 1.02), Vector3(half + 0.3, 2.5, 1.05), &"cloth", roof * Color(1.4, 1.4, 1.4, 1.0))
	mesher.solid_box(Vector3(-half, 0, -0.75), Vector3(half, 0.95, 0.75), &"cloth", Color(0.21, 0.16, 0.12, 0.5))
	var plank := Color(0.16, 0.1, 0.06, 0.4) if random.randf() < 0.6 else roof * 0.9
	for k in 9:
		var shade := plank * random.randf_range(0.6, 1.4)
		mesher.box(Vector3(-half + k * wide / 9.0 + 0.01, 0.06, 0.75), Vector3(-half + (k + 1) * wide / 9.0 - 0.01, 0.9, 0.775), &"cloth", Color(shade, 0.35), Vector2.ZERO, ["z-"])
	_goods(Rect2(-half + 0.1, -0.2, wide - 0.2, 0.85), 0.95)
	mesher.box(Vector3(-half + 0.05, 1.35, -0.68), Vector3(half - 0.05, 1.38, -0.4), &"cloth", Color(0.2, 0.15, 0.1, 0.5))
	_goods(Rect2(-half + 0.1, -0.66, wide - 0.2, 0.24), 1.38)
	for k in 3:
		mesher.block(Vector3((k - 1) * wide / 3.2, 1.9, 0.72), Vector3(0.24, 0.32, 0.24), &"light", Color(tone, 0.32))
	mesher.box(Vector3(-half + 0.2, 2.4, -0.04), Vector3(half - 0.2, 2.46, 0.04), &"light", Color(DecksPlan.WARM, 0.5))
	sign_board(Vector3(0, 3.0, 0.9), Vector2(minf(wide * 0.95, 3.0), minf(wide * 0.95, 3.0) / 4.0), false, 0.9, false)
	lamp(Vector3(0, 2.05, 0.5), tone, 1.6, 5.5)


## Small things in rows on a counter `high` metres up: crates of fruit, bowls, boxes, each kind in a patch of its own.
func _goods(area: Rect2, high: float) -> void:
	var x := area.position.x
	while x < area.end.x - 0.2:
		var patch := minf(random.randf_range(0.35, 0.6), area.end.x - x)
		var tint := Color.from_hsv(random.randf_range(0.0, 0.16) if random.randf() < 0.7 else random.randf(), random.randf_range(0.5, 0.95), random.randf_range(0.25, 0.7), 0.6)
		var each := random.randf_range(0.08, 0.15)
		var tall := each * random.randf_range(0.6, 1.8)
		if random.randf() < 0.6:
			mesher.box(Vector3(x, high, area.position.y), Vector3(x + patch - 0.05, high + 0.06, area.end.y), &"cloth", Color(0.22, 0.15, 0.09, 0.3), Vector2.ZERO, ["y-"])
		var z := area.position.y + each / 2.0
		while z < area.end.y:
			var across := x + each / 2.0
			while across < x + patch - each * 0.6:
				mesher.block(Vector3(across, high + 0.05, z), Vector3(each * 0.88, tall * random.randf_range(0.8, 1.15), each * 0.88), &"cloth", tint * random.randf_range(0.8, 1.2), Vector2.ZERO, ["y-"])
				across += each
			z += each
		x += patch


## A clipped bush over `area`, `high` metres tall, made of leaves turned every way.
func bush(area: Rect2, foot: float, high: float) -> void:
	mesher.box(Vector3(area.position.x + 0.1, foot, area.position.y + 0.1), Vector3(area.end.x - 0.1, foot + high - 0.1, area.end.y - 0.1), &"cloth", Color(0.012, 0.03, 0.015, 0.1))
	for k in int(area.get_area() * 85.0 + high * 60.0):
		var at := Vector3(random.randf_range(area.position.x, area.end.x), foot + random.randf() * high, random.randf_range(area.position.y, area.end.y))
		# most of them on the outside
		match random.randi() % 5:
			0, 1: at.y = foot + high
			2: at.z = area.end.y
			3: at.z = area.position.y
			4: at.x = _an_end(area)
		var turn := Basis.from_euler(Vector3(random.randf_range(-1.0, 1.0), random.randf() * TAU, random.randf_range(-0.8, 0.8)))
		var a := turn.x * random.randf_range(0.07, 0.13)
		var b := turn.y * random.randf_range(0.09, 0.16)
		var tint := Color(0.03, random.randf_range(0.07, 0.16), 0.04, 0.35)
		mesher.quad(at - a - b, at + a - b, at + a + b, at - a + b, &"cloth", tint)
		mesher.quad(at + a - b, at - a - b, at - a + b, at + a + b, &"cloth", tint)


## Either end of an area.
func _an_end(area: Rect2) -> float:
	return area.position.x if random.randf() < 0.5 else area.end.x


## A handrail along `line`, solid, `high` metres up.
func rail(line: PackedVector3Array, high := 1.05, tint := STEEL) -> void:
	for i in line.size() - 1:
		var a := line[i]
		var b := line[i + 1]
		var up := Vector3.UP * high
		mesher.bar(PackedVector3Array([a + up, b + up]), 0.035, &"metal", tint, 6)
		mesher.bar(PackedVector3Array([a + up * 0.5, b + up * 0.5]), 0.02, &"metal", tint, 4)
		var count := maxi(1, int(a.distance_to(b) / 1.4))
		for k in count + 1:
			var foot := a.lerp(b, float(k) / count)
			mesher.bar(PackedVector3Array([foot, foot + up]), 0.022, &"metal", tint, 4)
		mesher.solid_quad(a, b, b + up, a + up)


## Stairs from `foot`, the middle of their first edge, up along `way` (level): `count` steps of `rise` and `going`.
func stairs(foot: Vector3, way: Vector3, count: int, rise: float, going: float, wide: float) -> void:
	var side := way.cross(Vector3.UP).normalized() * wide / 2.0
	for i in count:
		var a := foot + way * going * i + Vector3.UP * rise * i
		var b := a + way * going + Vector3.UP * rise
		var low := a - side + Vector3.UP * (rise - 0.05)
		mesher.box(low, b + side, &"metal", Color(0.24, 0.23, 0.22, 0.35))
		mesher.solid(a - side, b + side)
		mesher.box(b - way * 0.05 - side + Vector3.UP * 0.002, b + side + Vector3.UP * 0.006, &"light", Color(DecksPlan.AMBER, 0.035), Vector2.ZERO, ["x-", "x+", "z-", "z+", "y-"])
	var top := foot + way * going * count + Vector3.UP * rise * count
	for edge: Vector3 in [side, -side]:
		var under := Vector3.DOWN * 0.18
		mesher.bar(PackedVector3Array([foot + edge + under * 0.2, top + edge + under]), 0.1, &"metal", STEEL, 4)
		rail(PackedVector3Array([foot + edge + Vector3.UP * rise, top + edge]))
