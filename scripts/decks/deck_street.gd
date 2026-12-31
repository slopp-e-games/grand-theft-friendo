class_name DeckStreet
extends RefCounted
## The city street on the deck: the deck itself with its holes, a road either side of the opening, sidewalks, shops
## in the feet of the towers, and the gate houses that the streets end in. Owns: what stands where on this level.

const Y := DecksPlan.DECK
const PLATE := Rect2(-120.0, -190.0, 260.0, 330.0)  ## solid and detailed; plain deck beyond it
const FAR := 760.0
const ROAD := Color(0.09, 0.09, 0.095, 0.62)
const WALK := Color(0.19, 0.19, 0.195, 0.4)
const LAMP := Color(0.8, 0.9, 1.0)

var kit: StreetKit
var towers: Towers


## Builds with `with`.
func _init(with: StreetKit) -> void:
	kit = with
	towers = Towers.new(with)


## The whole level.
func build() -> void:
	_deck()
	_walks()
	_rails()
	_lots()
	_gates()
	_furniture()


## The slab, with the opening, the Coil's hole and the stairs' hole.
func _deck() -> void:
	var m := kit.mesher
	m.at = Transform3D.IDENTITY
	var under := Color(0.17, 0.165, 0.16, 0.2)
	var holes: Array[Rect2] = [DecksPlan.OPENING, DecksPlan.COIL_HOLE, DecksPlan.STAIR_HOLE]
	m.slab(PLATE, holes, Y, DecksPlan.DECK_THICK, &"wet", ROAD, &"concrete", under)


## Raised walks: around the opening, down the middle, along the towers.
func _walks() -> void:
	var m := kit.mesher
	var top := Y + DecksPlan.CURB
	var opening := DecksPlan.OPENING
	var inner := DecksPlan.PROMENADE
	var north := -60.0
	var south := DecksPlan.DECK_SOUTH
	for part: Rect2 in [Rect2(-inner, north, inner * 2.0, opening.position.y - north), Rect2(-inner, opening.end.y, inner * 2.0, south - opening.end.y),
			Rect2(-inner, opening.position.y, inner + opening.position.x, opening.size.y), Rect2(opening.end.x, opening.position.y, inner - opening.end.x, opening.size.y)]:
		m.solid_box(Vector3(part.position.x, Y - 0.1, part.position.y), Vector3(part.end.x, top, part.end.y), &"wet", WALK, Vector2.RIGHT, ["y-"])
	for side: float in [-1.0, 1.0]:
		var hole := DecksPlan.STAIR_HOLE
		var from := side * DecksPlan.DECK_ROAD
		var to := side * (DecksPlan.DECK_WALL + 4.0)
		var cut := -DecksPlan.DECK_WALL + 0.6
		if side < 0.0:
			# the stairs come up level with the road, through the sidewalk
			m.solid_box(Vector3(from, Y - 0.1, north), Vector3(to, top, hole.position.y), &"wet", WALK, Vector2.RIGHT, ["y-"])
			m.solid_box(Vector3(from, Y - 0.1, hole.end.y), Vector3(to, top, south), &"wet", WALK, Vector2.RIGHT, ["y-"])
			m.solid_box(Vector3(from, Y - 0.1, hole.position.y), Vector3(cut + 1.2, top, hole.end.y), &"wet", WALK, Vector2.RIGHT, ["y-"])
		else:
			m.solid_box(Vector3(from, Y - 0.1, north), Vector3(to, top, south), &"wet", WALK, Vector2.RIGHT, ["y-"])
		# lane lines on the two roads
		var z := north + 2.0
		while z < south:
			var x := side * (inner + DecksPlan.DECK_ROAD) / 2.0
			m.box(Vector3(x - 0.07, Y, z), Vector3(x + 0.07, Y + 0.006, z + 3.0), &"paint", Color(0.72, 0.72, 0.68, 0.7), Vector2.ZERO, ["y-", "x-", "x+", "z-", "z+"])
			z += 9.0
		for k in 6:
			var x := side * (inner + 0.6 + k * 1.16)
			m.box(Vector3(x - 0.28, Y, north - 3.6), Vector3(x + 0.28, Y + 0.007, north - 0.6), &"paint", Color(0.66, 0.66, 0.62, 0.7), Vector2.ZERO, ["y-", "x-", "x+", "z-", "z+"])
	# the ground of the corners by the cross street, and the plaza around the Coil
	for area: Rect2 in [Rect2(-54, -63, 38, 15), Rect2(17, -63, 20, 15), Rect2(-24, -121, 48, 3.3), Rect2(-24, -118, 6.3, 36), Rect2(17.7, -118, 6.3, 36)]:
		m.solid_box(Vector3(area.position.x, Y - 0.1, area.position.y), Vector3(area.end.x, top, area.end.y), &"wet", WALK, Vector2.RIGHT, ["y-"])


## Walls and rails around the holes, with a line of light on the opening's edge.
func _rails() -> void:
	var m := kit.mesher
	m.at = Transform3D.IDENTITY
	var top := Y + DecksPlan.CURB
	var opening := DecksPlan.OPENING
	for edge: Array in [[opening.position, Vector2(opening.end.x, opening.position.y)], [Vector2(opening.end.x, opening.position.y), opening.end],
			[opening.end, Vector2(opening.position.x, opening.end.y)], [Vector2(opening.position.x, opening.end.y), opening.position]]:
		var a := Vector3(edge[0].x, top, edge[0].y)
		var b := Vector3(edge[1].x, top, edge[1].y)
		var into := (Vector3(opening.get_center().x, top, opening.get_center().y) - (a + b) / 2.0).normalized()
		m.solid_box(a.min(b) - into.abs() * 0.12, a.max(b) + into.abs() * 0.12 + Vector3.UP * 0.55, &"concrete", Color(0.3, 0.3, 0.3, 0.25))
		m.box(a.min(b) + into * 0.14 - into.abs() * 0.01 + Vector3.UP * 0.2, a.max(b) + into * 0.14 + into.abs() * 0.01 + Vector3.UP * 0.3, &"light", Color(DecksPlan.AMBER.lerp(Color.WHITE, 0.15), 0.4))
		kit.rail(PackedVector3Array([a + Vector3.UP * 0.55, b + Vector3.UP * 0.55]), 0.55)
	var hole := DecksPlan.COIL_HOLE
	kit.rail(PackedVector3Array([Vector3(-7.6, Y, hole.end.y), Vector3(hole.position.x, Y, hole.end.y), Vector3(hole.position.x, Y, hole.position.y),
			Vector3(hole.end.x, Y, hole.position.y), Vector3(hole.end.x, Y, hole.end.y), Vector3(7.6, Y, hole.end.y)]), 1.1)
	hole = DecksPlan.STAIR_HOLE
	kit.rail(PackedVector3Array([Vector3(hole.end.x, top, hole.position.y), Vector3(hole.position.x, Y, hole.position.y), Vector3(hole.position.x, Y, hole.end.y), Vector3(hole.end.x, top, hole.end.y)]), 1.1)
	# a lit frame over the stairs down
	for z: float in [hole.position.y - 0.1, hole.end.y + 0.1]:
		m.box(Vector3(hole.end.x - 0.1, top, z - 0.08), Vector3(hole.end.x + 0.1, top + 3.0, z + 0.08), &"metal", StreetKit.STEEL)
	m.box(Vector3(hole.end.x - 0.1, top + 2.9, hole.position.y - 0.18), Vector3(hole.end.x + 0.1, top + 3.0, hole.end.y + 0.18), &"light", Color(DecksPlan.CYAN, 0.5))
	kit.lamp(Vector3(hole.end.x + 0.5, top + 2.6, hole.get_center().y), DecksPlan.CYAN, 1.3, 7.0)


## Towers with shops in their feet along both sides, and the big one at the end of the view.
func _lots() -> void:
	var r := kit.random
	var wall := DecksPlan.DECK_WALL
	for side: float in [-1.0, 1.0]:
		var z := -47.0
		while z < DecksPlan.DECK_SOUTH - 6.0:
			var wide := StreetKit.FLAT_WIDE * r.randi_range(8, 11)
			if side < 0.0 and z < 1.0 and z + wide > 0.0:
				wide = floorf((0.9 - z) / StreetKit.FLAT_WIDE) * StreetKit.FLAT_WIDE
			if side < 0.0 and z >= 0.0 and z < 8.0:
				z = 8.0
			wide = minf(wide, DecksPlan.DECK_SOUTH - z)
			if wide < 8.0:
				z += maxf(wide, 1.0)
				continue
			_lot(Vector3(side * wall, Y + DecksPlan.CURB, z + wide / 2.0), Vector3(-side, 0, 0), wide, 26.0, r.randf_range(34.0, 120.0))
			z += wide + 0.4
	# north of the cross street, either side of the Coil, and behind it
	for side: float in [-1.0, 1.0]:
		_lot(Vector3(side * 40.0, Y, -86.0), Vector3(0, 0, 1), StreetKit.FLAT_WIDE * 11.0, 34.0, r.randf_range(70.0, 130.0))
	_lot(Vector3(0, Y, -124.0), Vector3(0, 0, 1), StreetKit.FLAT_WIDE * 16.0, 40.0, 190.0)
	kit.mesher.at = StreetKit.frame(Vector3(0, Y + 32.0, -123.4), Vector3(0, 0, 1))
	kit.sign_board(Vector3(-13.5, 12.0, 1.0), Vector2(6.5, 26.0), false, 0.8, false)
	kit.sign_board(Vector3(6.0, 6.0, 1.0), Vector2(22.0, 5.5), false, 0.8, false)
	kit.mesher.at = Transform3D.IDENTITY


## One lot: shops along the street, a tower over them. `foot` is the middle of its front. Where one of `DeckStores` is,
## it leaves the room empty.
func _lot(foot: Vector3, toward: Vector3, wide: float, deep: float, high: float) -> void:
	var m := kit.mesher
	var r := kit.random
	var place := StreetKit.frame(foot, toward)
	var along := -wide / 2.0
	var room := DeckStores.room_in(place, wide)
	while along < wide / 2.0 - 0.5:
		if absf(along - room.x) < 0.1:
			along = room.y
			continue
		var shop: float = minf(minf(StreetKit.FLAT_WIDE * r.randi_range(2, 3), (room.x if room.x > along else INF) - along), wide / 2.0 - along)
		m.at = place * Transform3D(Basis(), Vector3(along + shop / 2.0, 0, 0))
		if r.randf() < 0.72 and shop > 4.0:
			kit.shop(shop)
		else:
			_lobby(shop)
		along += shop
	m.at = place
	m.solid_box(Vector3(-wide / 2.0, StreetKit.SHOP_HIGH - 0.05, -2.0), Vector3(wide / 2.0, StreetKit.SHOP_HIGH + 0.55, 0.3), &"concrete", Color(0.16, 0.165, 0.17, 0.3))
	if room == Vector2.INF:
		m.solid(Vector3(-wide / 2.0, 0, -deep), Vector3(wide / 2.0, StreetKit.SHOP_HIGH, -1.1))
	else:
		m.solid(Vector3(-wide / 2.0, 0, -deep), Vector3(room.x, StreetKit.SHOP_HIGH, -1.1))
		m.solid(Vector3(room.y, 0, -deep), Vector3(wide / 2.0, StreetKit.SHOP_HIGH, -1.1))
		m.solid(Vector3(room.x, 0, -deep), Vector3(room.y, StreetKit.SHOP_HIGH, -DeckStores.DEEP))
	if r.randf() < 0.75:
		kit.sign_board(Vector3(r.randf_range(-0.4, 0.4) * wide, 11.0, 1.6), Vector2(1.9, 7.6), true, 0.9)
	var size := Vector3(deep, high, wide) if toward.x != 0.0 else Vector3(wide, high, deep)
	towers.tower(foot - toward * deep / 2.0, size, 0.75, 0.75, StreetKit.SHOP_HIGH + 0.3)


## A glass front with a lit hall behind it.
func _lobby(wide: float) -> void:
	var m := kit.mesher
	var half := wide / 2.0
	m.box(Vector3(-half, 0, -1.4), Vector3(half, StreetKit.SHOP_HIGH, -1.3), &"facade", Color(0.2, 0.2, 0.21, 1.0), Vector2(1.0, kit.random.randi() % 90), ["x-", "x+", "y-", "y+", "z-"])
	for x: float in [-half, half]:
		m.box(Vector3(x - 0.25, 0, -1.4), Vector3(x + 0.25, StreetKit.SHOP_HIGH, 0.1), &"concrete", Color(0.15, 0.155, 0.16, 0.4))
	m.box(Vector3(-half + 0.3, StreetKit.SHOP_HIGH - 0.24, -1.0), Vector3(half - 0.3, StreetKit.SHOP_HIGH - 0.18, -0.9), &"light", Color(LAMP, 0.35))
	m.solid(Vector3(-half, 0, -2.0), Vector3(half, StreetKit.SHOP_HIGH, -1.3))
	kit.lamp(Vector3(0, 3.2, 0.2), LAMP, 0.9, 6.0)


## Houses across the streets' ends with openings that the cars go through.
func _gates() -> void:
	var middle := (DecksPlan.CROSS.x + DecksPlan.CROSS.y) / 2.0
	_gate(StreetKit.frame(Vector3(0, Y, DecksPlan.DECK_SOUTH), Vector3(0, 0, -1)), 24.0, 40.0, [Vector2(-16.6, -8.4), Vector2(8.4, 16.6)])
	_gate(StreetKit.frame(Vector3(DecksPlan.DECK_WEST, Y, middle), Vector3(1, 0, 0)), 11.0, 11.0, [Vector2(-7.2, 7.2)])
	_gate(StreetKit.frame(Vector3(DecksPlan.DECK_EAST, Y, middle), Vector3(-1, 0, 0)), 11.0, 11.0, [Vector2(-7.2, 7.2)])


## One gate house, `half` metres to either side, with `ways` through it (from and to, across).
func _gate(place: Transform3D, half: float, high: float, ways: Array) -> void:
	var m := kit.mesher
	m.at = place
	var arch := 5.6
	var deep := DecksPlan.TUNNEL
	var tint := Color(0.2, 0.19, 0.185, 0.35)
	m.solid_box(Vector3(-half, arch, -deep), Vector3(half, high, 0), &"facade", tint, Vector2(0.0, 77.0), ["y-"])
	m.box(Vector3(-half, arch - 0.02, -deep), Vector3(half, arch, 0), &"concrete", Color(0.12, 0.12, 0.12, 0.2))
	m.solid_box(Vector3(-half - 0.3, high, -deep), Vector3(half + 0.3, high + 1.0, 0.3), &"concrete", Color(0.14, 0.14, 0.14, 0.2))
	var from := -half
	for way: Vector2 in ways + [Vector2(half, half)]:
		if way.x > from:
			m.solid_box(Vector3(from, 0, -deep), Vector3(way.x, arch, 0), &"concrete", Color(0.2, 0.195, 0.19, 0.25))
		from = way.y
		if way.y > way.x:
			m.solid_box(Vector3(way.x, 0, -deep - 0.5), Vector3(way.y, arch, -deep), &"concrete", Color(0.02, 0.02, 0.02, 0.0))
			m.box(Vector3(way.x, arch - 0.05, 0.0), Vector3(way.y, arch + 0.2, 0.12), &"light", Color(DecksPlan.AMBER, 0.35))
			kit.lamp(Vector3((way.x + way.y) / 2.0, arch - 0.9, -3.0), DecksPlan.AMBER, 1.7, 10.0)
	kit.sign_board(Vector3(0, arch + 3.2, 0.25), Vector2(minf(half * 0.9, 14.0), minf(half * 0.9, 14.0) / 4.0), false, 0.85)
	m.at = Transform3D.IDENTITY


## Lamps along the curbs, benches, planters and kiosks in the middle.
func _furniture() -> void:
	var m := kit.mesher
	var r := kit.random
	var top := Y + DecksPlan.CURB
	for side: float in [-1.0, 1.0]:
		var z := -54.0
		while z < DecksPlan.DECK_SOUTH - 6.0:
			_lamp_post(Vector3(side * (DecksPlan.PROMENADE - 0.5), top, z), Vector3(side, 0, 0))
			if not (side < 0.0 and absf(z + 8.0 - 4.0) < 5.0):
				_lamp_post(Vector3(side * (DecksPlan.DECK_ROAD + 0.6), top, z + 8.0), Vector3(-side, 0, 0))
			z += 16.0
	for z: float in [-52.0, -42.0, -32.0, -22.0, 44.0, 54.0, 64.0, 74.0, 84.0, 94.0]:
		for side: float in [-1.0, 1.0]:
			m.at = StreetKit.frame(Vector3(side * 5.2, top, z), Vector3(side, 0, 0))
			if r.randf() < 0.45:
				kit.stall(r.randf_range(2.6, 3.4))
			else:
				# a planter with a clipped bush, and a bench before it
				m.solid_box(Vector3(-1.5, 0, -0.9), Vector3(1.5, 0.55, 0.1), &"concrete", Color(0.24, 0.24, 0.24, 0.3))
				kit.bush(Rect2(-1.35, -0.78, 2.7, 0.76), 0.5, r.randf_range(0.5, 0.95))
				m.solid_box(Vector3(-1.4, 0.38, 0.3), Vector3(1.4, 0.46, 0.75), &"cloth", Color(0.25, 0.15, 0.08, 0.5))
				m.box(Vector3(-1.4, 0.34, 0.72), Vector3(1.4, 0.37, 0.75), &"light", Color(DecksPlan.CYAN, 0.2))
	m.at = Transform3D.IDENTITY


## A street lamp with its arm over the road.
func _lamp_post(foot: Vector3, toward: Vector3) -> void:
	var m := kit.mesher
	m.at = StreetKit.frame(foot, toward)
	m.solid_box(Vector3(-0.08, 0, -0.08), Vector3(0.08, 7.0, 0.08), &"metal", StreetKit.STEEL)
	m.box(Vector3(-0.05, 6.9, -0.4), Vector3(0.05, 7.0, 2.2), &"metal", StreetKit.STEEL)
	m.box(Vector3(-0.14, 6.82, 0.7), Vector3(0.14, 6.9, 2.2), &"light", Color(LAMP, 0.8))
	kit.lamp(Vector3(0, 6.2, 1.6), LAMP, 2.4, 12.0)
	m.at = Transform3D.IDENTITY
