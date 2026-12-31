class_name DeckStores
extends RefCounted
## The clinic and the gear shop, each a room in the foot of a tower along the deck's street. Owns: which rooms those are,
## what stands in them and where in them one is served. `DeckStreet` leaves the rooms empty.

const WIDE := StreetKit.FLAT_WIDE * 3.0
const DEEP := 7.6
const HIGH := 3.5
const DOOR := 1.5  ## metres from its middle to either side
const WALL := 0.16  ## thicker than the posts of the shops next door
const CANOPY := 1.9  ## metres over the walk: towers stand out over their shops by up to half a window
const UP := DecksPlan.DECK + DecksPlan.CURB
## The middle of each front, along the street. Both lots begin at the same place with any seed: west after the stairs,
## east at the north end; the rooms are the third to fifth and the sixth to eighth window of them.
const CLINIC_Z := 8.0 + StreetKit.FLAT_WIDE * 3.5
const GEAR_Z := -47.0 + StreetKit.FLAT_WIDE * 6.5
const COLD := Color(0.75, 0.95, 1.0)
const WHITE := Color(0.5, 0.54, 0.56, 0.35)
const INK := Color(0.01, 0.07, 0.09)
const RUST := Color(0.27, 0.15, 0.09, 0.4)

var kit: StreetKit
var stock: StoreStock


## Builds with `with`.
func _init(with: StreetKit) -> void:
	kit = with
	stock = StoreStock.new(with)


## Both of them.
func build() -> void:
	_clinic()
	_gear()
	kit.mesher.at = Transform3D.IDENTITY


## Where each is: the middle of its front on the ground, facing the street; the room lies behind, toward -Z.
static func frames() -> Dictionary[StringName, Transform3D]:
	return {&"clinic": StreetKit.frame(Vector3(-DecksPlan.DECK_WALL, UP, CLINIC_Z), Vector3(1, 0, 0)), &"gear": StreetKit.frame(Vector3(DecksPlan.DECK_WALL, UP, GEAR_Z), Vector3(-1, 0, 0))}


## From where to where along a lot's front one of the rooms is, or `Vector2.INF`.
static func room_in(lot: Transform3D, wide: float) -> Vector2:
	for place: Transform3D in frames().values():
		var at := lot.affine_inverse() * place.origin
		if absf(at.z) < 1.0 and absf(at.x) < wide / 2.0:
			return Vector2(at.x - WIDE / 2.0, at.x + WIDE / 2.0)
	return Vector2.INF


## Who serves: behind each desk, facing the door.
static func clerks() -> Array[Transform3D]:
	return [frames()[&"clinic"] * Transform3D(Basis(), Vector3(2.1, 0, -5.9)), frames()[&"gear"] * Transform3D(Basis(), Vector3(2.0, 0, -5.9))]


## What isn't in the street's own meshes: the glass, the names, and where one is served.
static func furnish(parent: Node3D) -> void:
	var places := frames()
	var half := WIDE / 2.0
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.75, 0.93, 1.0, 0.1)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic = 0.4
	glass.roughness = 0.05
	for store in places:
		var colour := COLD if store == &"clinic" else DecksPlan.AMBER
		var spot := StoreSpot.in_box(store, AABB(Vector3(-half + 0.2, 0.0, -DEEP), Vector3(WIDE - 0.4, 2.4, DEEP - 0.3)))
		spot.transform = places[store]
		parent.add_child(spot)
		var hang := func(text: String, at: Vector3, turn: float, high: float) -> void:
			parent.add_child(StoreStock.words(text, places[store] * Transform3D(Basis(Vector3.UP, turn), at), high, INK if store == &"clinic" and high < 1.0 else colour * 1.7))
		hang.call("CLINIC" if store == &"clinic" else "GEAR", Vector3(0.0, 4.78, CANOPY + 0.02), 0.0, 1.0)
		var walls := ["PAINT EYES", "LOFT", "THREADWRISTS"] if store == &"clinic" else ["WINGPACK", "GRAPPLE", "PARACHUTE"]
		hang.call(walls[0], Vector3(-half + WALL + 0.03, 2.86, -2.3), PI / 2.0, 0.26)
		hang.call(walls[1], Vector3(half - WALL - 0.03, 2.86, -2.3), -PI / 2.0, 0.26)
		hang.call(walls[2], Vector3(1.9 if store == &"clinic" else 0.0, 3.1, -DEEP + 0.03), 0.0, 0.26)
		for side: float in [-1.0, 1.0]:
			var mesh := BoxMesh.new()
			mesh.size = Vector3(half - DOOR, HIGH - 0.3, 0.04)
			mesh.material = glass
			var drawn := MeshInstance3D.new()
			drawn.mesh = mesh
			drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			drawn.transform = places[store] * Transform3D(Basis(), Vector3(side * (half + DOOR) / 2.0, 0.3 + mesh.size.y / 2.0, -0.12))
			parent.add_child(drawn)


## An empty room with a window either side of its door, and the board that the name stands on.
func _shell(place: Transform3D, wall: Color, ground: Color, glow: Color) -> void:
	var m := kit.mesher
	m.at = place
	var half := WIDE / 2.0
	# the walk ends four metres in; from there on the room has its own floor
	m.solid_box(Vector3(-half, -0.3, -DEEP), Vector3(half, 0.006, -0.1), &"wet", ground, Vector2.RIGHT, ["y-"])
	m.solid_box(Vector3(-half, 0, -DEEP - 0.1), Vector3(half, HIGH, -DEEP), &"concrete", wall)
	m.solid_box(Vector3(-half, HIGH, -DEEP), Vector3(half, StreetKit.SHOP_HIGH + 0.2, 0.0), &"concrete", wall * Color(0.6, 0.6, 0.6, 1.0))
	for side: float in [-1.0, 1.0]:
		m.solid_box(Vector3(side * half - WALL, 0, -DEEP), Vector3(side * half + WALL, StreetKit.SHOP_HIGH, 0.12), &"concrete", wall)
		m.solid_box(Vector3(side * half, 0, -0.2), Vector3(side * DOOR, 0.3, -0.04), &"concrete", wall)
		m.solid(Vector3(side * half, 0, -0.2), Vector3(side * DOOR, HIGH, -0.04))
		m.box(Vector3(side * DOOR - 0.04, 0, -0.2), Vector3(side * DOOR + 0.04, HIGH, 0.0), &"light", Color(glow, 0.3))
	m.solid_box(Vector3(-half, 4.05, 0.0), Vector3(half, 4.2, CANOPY + 0.1), &"metal", StreetKit.DARK)
	m.box(Vector3(-2.3, 4.2, CANOPY - 0.13), Vector3(2.3, 5.3, CANOPY), &"metal", StreetKit.DARK)
	m.box(Vector3(-half, 4.09, CANOPY + 0.1), Vector3(half, 4.15, CANOPY + 0.12), &"light", Color(glow, 0.6))
	m.box(Vector3(-half + 0.1, HIGH - 0.06, 0.0), Vector3(half - 0.1, HIGH, 0.06), &"light", Color(glow, 0.6))
	for x: float in [-2.4, 0.0, 2.4]:
		m.box(Vector3(x - 0.08, HIGH - 0.05, -DEEP + 0.7), Vector3(x + 0.08, HIGH - 0.01, -0.7), &"light", Color(glow.lerp(Color.WHITE, 0.4), 0.55))
	for z: float in [-1.7, -5.2]:
		for x: float in [-2.0, 2.0]:
			kit.lamp(Vector3(x, 2.7, z), glow, 0.8 if wall == WHITE else 1.3, 5.5)
	kit.lamp(Vector3(0.0, 2.7, 1.1), glow, 1.3, 6.0)


## The frame of something that stands against the left (-1) or right (1) wall, `z` along it, facing into the room.
func _against(place: Transform3D, side: float, z: float) -> Transform3D:
	return place * StreetKit.frame(Vector3(side * (WIDE / 2.0 - WALL), 0, z), Vector3(-side, 0, 0))


## Bright and white: eyes and legs in lit cases, arms over a wall of drawers, a chair under a ring of light.
func _clinic() -> void:
	var m := kit.mesher
	var place := frames()[&"clinic"]
	_shell(place, WHITE, Color(0.55, 0.58, 0.6, 0.3), COLD)
	var half := WIDE / 2.0
	var hues: Array[Color] = [DecksPlan.CYAN, DecksPlan.MAGENTA, DecksPlan.MINT, DecksPlan.AMBER]
	m.at = _against(place, -1.0, -2.3)
	stock.rack(3.0, 0.4, [0.55, 0.98, 1.41, 1.84], WHITE, COLD, 0.36, func(foot: Vector3) -> void: stock.eyes(foot, hues[kit.random.randi() % 4]))
	m.at = _against(place, 1.0, -2.3)
	stock.rack(3.0, 0.4, [0.3, 0.92, 1.54], WHITE, COLD, 0.25, stock.loft)
	# drawers along the back, each with a lit handle, and arms on top of them
	m.at = place * Transform3D(Basis(), Vector3(0, 0, -DEEP))
	for column in 10:
		for row in 4:
			var at := Vector3(-half + 0.35 + column * 0.74, 0.1 + row * 0.42, 0.0)
			m.box(at, at + Vector3(0.68, 0.37, 0.5), &"metal", Color(0.5, 0.53, 0.55, 0.5), Vector2.ZERO, ["z-"])
			m.box(at + Vector3(0.2, 0.28, 0.5), at + Vector3(0.48, 0.3, 0.515), &"light", Color(COLD, 0.35))
	m.solid(Vector3(-half, 0.0, 0.0), Vector3(half, 1.8, 0.5))
	m.box(Vector3(-half + 0.3, 1.78, 0.0), Vector3(half - 0.3, 1.8, 0.52), &"metal", WHITE)
	m.box(Vector3(-half + 0.3, 2.42, 0.0), Vector3(half - 0.3, 2.46, 0.1), &"light", Color(COLD, 0.6))
	for k in 12:
		stock.threadwrist(Vector3(-half + 0.75 + k * 0.6, 1.8, 0.28))
	# in the windows: a pair of legs, and arms, on white blocks
	m.at = place
	for side: float in [-1.0, 1.0]:
		m.solid_box(Vector3(side * 2.8 - 0.6, 0, -0.9), Vector3(side * 2.8 + 0.6, 0.85, -0.4), &"concrete", WHITE)
		m.box(Vector3(side * 2.8 - 0.6, 0.8, -0.4), Vector3(side * 2.8 + 0.6, 0.83, -0.385), &"light", Color(COLD, 0.5))
		for k in 3:
			var foot := Vector3(side * 2.8 - 0.36 + k * 0.36, 0.85, -0.65)
			if side < 0.0:
				stock.threadwrist(foot)
			else:
				stock.loft(foot)
	# the chair: a foot, a seat, a tilted back, two arm rests
	var seat := Color(0.05, 0.16, 0.19, 0.6)
	m.at = place * Transform3D(Basis(Vector3.UP, deg_to_rad(24.0)), Vector3(-1.7, 0.0, -5.2))
	m.column(Vector3.ZERO, 0.3, 0.06, &"metal", StreetKit.STEEL)
	m.column(Vector3.ZERO, 0.07, 0.5, &"metal", StreetKit.STEEL)
	m.solid_box(Vector3(-0.32, 0.46, -0.3), Vector3(0.32, 0.6, 0.95), &"cloth", seat)
	for side: float in [-1.0, 1.0]:
		m.box(Vector3(side * 0.42 - 0.07, 0.72, -0.2), Vector3(side * 0.42 + 0.07, 0.79, 0.45), &"cloth", seat)
	m.at = m.at * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-32.0)), Vector3(0.0, 0.53, -0.28))
	m.box(Vector3(-0.3, 0.0, -0.07), Vector3(0.3, 0.85, 0.07), &"cloth", seat)
	m.box(Vector3(-0.15, 0.9, -0.05), Vector3(0.15, 1.12, 0.07), &"cloth", seat)
	m.at = place
	var ring := PackedVector3Array()
	for k in 21:
		ring.append(Vector3(-1.7 + cos(TAU * k / 20.0) * 0.55, 2.55, -5.3 + sin(TAU * k / 20.0) * 0.55))
	m.bar(ring, 0.035, &"light", Color(Color.WHITE, 0.9), 6)
	m.bar(PackedVector3Array([Vector3(-1.7, 2.6, -5.85), Vector3(-1.7, HIGH, -5.85)]), 0.03, &"metal", StreetKit.STEEL)
	# the desk, with a screen that lists the slots
	m.solid_box(Vector3(1.2, 0.0, -5.4), Vector3(3.0, 1.0, -4.8), &"concrete", WHITE)
	m.box(Vector3(1.2, 0.12, -4.8), Vector3(3.0, 0.16, -4.78), &"light", Color(DecksPlan.CYAN, 0.5))
	stock.screen(Vector3(2.6, 1.0, -5.1), DecksPlan.CYAN)


## Rust and wood: packs on the left, hooks on the right, parachutes under a spread wingsuit, figures in the windows.
func _gear() -> void:
	var m := kit.mesher
	var place := frames()[&"gear"]
	_shell(place, RUST, Color(0.12, 0.115, 0.11, 0.4), DecksPlan.WARM)
	var half := WIDE / 2.0
	var amber := DecksPlan.AMBER
	m.at = _against(place, -1.0, -2.3)
	stock.rack(3.2, 0.42, [0.25, 1.0, 1.75], StoreStock.WOOD, amber, 0.78, stock.wingpack)
	# hooks on a board with pegs, over their cartons
	m.at = _against(place, 1.0, -2.3)
	m.box(Vector3(-1.6, 0.95, 0.0), Vector3(1.6, 2.55, 0.04), &"cloth", Color(0.13, 0.13, 0.13, 0.3))
	for k in 14:
		var at := Vector3(-1.38 + (k % 7) * 0.46, 1.72 + (k / 7) * 0.7, 0.13)
		m.box(at + Vector3(-0.01, -0.12, -0.1), at + Vector3(0.01, -0.1, 0.03), &"metal", StreetKit.STEEL)
		stock.grapple(at)
	m.box(Vector3(-1.5, 2.58, 0.02), Vector3(1.5, 2.62, 0.1), &"light", Color(amber, 0.6))
	m.solid_box(Vector3(-1.6, 0.0, 0.0), Vector3(1.6, 0.4, 0.5), &"cloth", StoreStock.WOOD)
	for k in 8:
		stock.carton(Vector3(-1.36 + k * 0.39, 0.4, 0.26), Vector3(0.33, 0.2 + 0.2 * (k % 3 % 2), 0.32), StoreStock.LABELS[k % 6])
	# parachutes on the back wall, under the wings
	m.at = place * Transform3D(Basis(), Vector3(0, 0, -DEEP))
	var tints: Array[Color] = [Color(0.55, 0.09, 0.06, 0.4), Color(0.08, 0.25, 0.14, 0.4), Color(0.6, 0.35, 0.05, 0.4), StoreStock.BLUE]
	stock.rack(6.6, 0.42, [0.3, 0.92], StoreStock.WOOD, amber, 0.5, func(foot: Vector3) -> void: stock.parachute(foot, tints[kit.random.randi() % 4]))
	for side: float in [-1.0, 1.0]:
		var a := Vector3(side * 0.28, 2.75, 0.1)
		var b := Vector3(side * 0.33, 1.85, 0.1)
		var c := Vector3(side * 1.9, 2.45, 0.1)
		if side > 0.0:
			m.quad(b, c, c + Vector3(0, 0.14, 0), a, &"cloth", StoreStock.BLUE)
		else:
			m.quad(c, b, a, c + Vector3(0, 0.14, 0), &"cloth", StoreStock.BLUE)
	m.quad(Vector3(-0.35, 1.65, 0.11), Vector3(0.35, 1.65, 0.11), Vector3(0.28, 2.8, 0.11), Vector3(-0.28, 2.8, 0.11), &"cloth", StoreStock.BLUE * 1.3)
	# a table in the middle with rope and hooks to pick up
	m.at = place
	m.solid_box(Vector3(-1.9, 0.0, -4.7), Vector3(-0.5, 0.8, -3.7), &"cloth", StoreStock.WOOD)
	for k in 3:
		var at := Vector3(-1.6 + k * 0.4, 0.8, -4.0)
		for turn in 4:
			m.column(at + Vector3(0, turn * 0.045, 0), 0.15 - 0.01 * (turn % 2), 0.04, &"cloth", [Color(0.75, 0.35, 0.05, 0.4), Color(0.6, 0.58, 0.5, 0.4), Color(0.1, 0.35, 0.4, 0.4)][k], 14)
		stock.carton(Vector3(-1.6 + k * 0.4, 0.8, -4.45), Vector3(0.32, 0.22, 0.28), StoreStock.LABELS[k + 1])
	# a figure in either window, its back to the street, wearing what is sold
	for side: float in [-1.0, 1.0]:
		m.at = place * Transform3D(Basis(), Vector3(side * 2.8, 0, -0.95))
		m.solid_box(Vector3(-0.6, 0, -0.45), Vector3(0.6, 0.35, 0.45), &"cloth", StoreStock.WOOD)
		stock.dummy(Vector3(0, 0.35, 0))
		if side < 0.0:
			stock.wingpack(Vector3(0, 1.25, 0.19))
		else:
			stock.parachute(Vector3(0, 1.28, 0.2))
	# the bench, with a screen
	m.at = place
	m.solid_box(Vector3(1.0, 0.0, -5.4), Vector3(3.0, 0.95, -4.7), &"cloth", StoreStock.WOOD)
	m.box(Vector3(1.0, 0.2, -4.7), Vector3(3.0, 0.24, -4.68), &"light", Color(amber, 0.5))
	stock.screen(Vector3(2.55, 0.95, -5.05), amber)
	for k in 13:
		m.box(Vector3(-half + 0.2 + k * 0.6, 0.007, -0.5), Vector3(-half + 0.5 + k * 0.6, 0.012, -0.3), &"paint", Color(0.8, 0.5, 0.05, 0.6))
