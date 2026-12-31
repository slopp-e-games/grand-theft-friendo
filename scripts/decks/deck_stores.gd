class_name DeckStores
extends RefCounted
## The clinic and the gear shop, on the deck at either end of its opening. Owns: where they stand, what they look like
## and where in them one is served.

const WIDE := 7.4
const HIGH := 3.5
const CLINIC := Vector3(0.0, 0.0, -20.2)  ## the middle of its floor; it faces the opening, south
const CLINIC_DEEP := 6.4
const GEAR := Vector3(0.0, 0.0, 39.8)  ## and this one north, with fourteen metres of nothing before it
const GEAR_DEEP := 5.0
const UP := DecksPlan.DECK + DecksPlan.CURB
const WHITE := Color(0.72, 0.76, 0.78, 0.35)
const COLD := Color(0.75, 0.95, 1.0)

var kit: StreetKit


## Builds with `with`.
func _init(with: StreetKit) -> void:
	kit = with


## Both of them.
func build() -> void:
	_clinic()
	_gear()
	kit.mesher.at = Transform3D.IDENTITY


## Where each stands: its middle on the ground, facing out of its door.
static func frames() -> Dictionary[StringName, Transform3D]:
	return {&"clinic": StreetKit.frame(CLINIC + Vector3.UP * UP, Vector3(0, 0, 1)), &"gear": StreetKit.frame(GEAR + Vector3.UP * UP, Vector3(0, 0, -1))}


## What isn't in the street's own meshes: the glass, the names over the doors, and where one is served.
static func furnish(parent: Node3D) -> void:
	var places := frames()
	for store in places:
		var deep := CLINIC_DEEP if store == &"clinic" else GEAR_DEEP
		var spot := StoreSpot.in_box(store, AABB(Vector3(-WIDE / 2.0 + 0.2, 0.0, -deep / 2.0), Vector3(WIDE - 0.4, 2.4, deep + 0.6)))
		spot.transform = places[store]
		parent.add_child(spot)
		var words := Label3D.new()
		words.text = "CLINIC" if store == &"clinic" else "GEAR"
		words.font_size = 160
		words.pixel_size = 0.0062
		words.outline_size = 0
		words.modulate = COLD * 1.7 if store == &"clinic" else DecksPlan.AMBER * 1.7
		words.transform = places[store] * Transform3D(Basis(), Vector3(0.0, HIGH + 0.62, deep / 2.0 + 0.24))
		parent.add_child(words)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.75, 0.93, 1.0, 0.13)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic = 0.4
	glass.roughness = 0.05
	var side := CLINIC_DEEP - 0.5
	for pane: AABB in [AABB(Vector3(-WIDE / 2.0, 0.3, -side / 2.0), Vector3(0.04, HIGH - 0.4, side)), AABB(Vector3(WIDE / 2.0 - 0.04, 0.3, -side / 2.0), Vector3(0.04, HIGH - 0.4, side)),
			AABB(Vector3(-WIDE / 2.0 + 0.2, 0.3, CLINIC_DEEP / 2.0 - 0.1), Vector3(2.0, HIGH - 0.4, 0.04)), AABB(Vector3(WIDE / 2.0 - 2.2, 0.3, CLINIC_DEEP / 2.0 - 0.1), Vector3(2.0, HIGH - 0.4, 0.04))]:
		var mesh := BoxMesh.new()
		mesh.size = pane.size
		mesh.material = glass
		var drawn := MeshInstance3D.new()
		drawn.mesh = mesh
		drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drawn.transform = places[&"clinic"] * Transform3D(Basis(), pane.get_center())
		parent.add_child(drawn)


## Bright, white, glass on three sides: a chair under a ring of light, and drawers of parts behind it.
func _clinic() -> void:
	var m := kit.mesher
	m.at = frames()[&"clinic"]
	var half := WIDE / 2.0
	var deep := CLINIC_DEEP / 2.0
	m.box(Vector3(-half, 0.0, -deep), Vector3(half, 0.03, deep), &"wet", Color(0.55, 0.58, 0.6, 0.3), Vector2.RIGHT, ["y-"])
	_shell(half, deep, WHITE)
	# low walls that carry the glass, open in the middle of the front
	for side: float in [-1.0, 1.0]:
		m.solid_box(Vector3(side * half - 0.06, 0.0, -deep), Vector3(side * half + 0.06, 0.3, deep), &"concrete", WHITE)
		m.solid(Vector3(side * half - 0.06, 0.0, -deep), Vector3(side * half + 0.06, HIGH, deep))
		m.solid_box(Vector3(side * half, 0.0, deep - 0.12), Vector3(side * 1.5, 0.3, deep), &"concrete", WHITE)
		m.solid(Vector3(side * half, 0.0, deep - 0.12), Vector3(side * 1.5, HIGH, deep))
		m.box(Vector3(side * 1.5 - 0.03, 0.0, deep - 0.1), Vector3(side * 1.5 + 0.03, HIGH, deep), &"light", Color(COLD, 0.25))
	# drawers over the whole back wall, each with a lit handle, and a shelf of arms and eyes over them
	for column in 9:
		for row in 4:
			var at := Vector3(-half + 0.5 + column * 0.72, 0.1 + row * 0.42, -deep + 0.2)
			m.box(at, at + Vector3(0.66, 0.37, 0.4), &"metal", Color(0.5, 0.53, 0.55, 0.5), Vector2.ZERO, ["z-"])
			m.box(at + Vector3(0.2, 0.28, 0.4), at + Vector3(0.46, 0.3, 0.415), &"light", Color(COLD, 0.35))
	m.solid(Vector3(-half, 0.0, -deep), Vector3(half, 1.8, -deep + 0.6))
	for k in 7:
		var foot := Vector3(-half + 0.9 + k * 0.93, 1.8, -deep + 0.36)
		m.block(foot, Vector3(0.24, 0.05, 0.24), &"metal", StreetKit.STEEL)
		m.bar(PackedVector3Array([foot + Vector3(0, 0.05, 0), foot + Vector3(0.02, 0.32, 0.02), foot + Vector3(-0.04, 0.6, 0.06)]), 0.045, &"metal", Color(0.72, 0.6, 0.5, 0.6) if k % 2 else Color(0.2, 0.22, 0.25, 0.6), 8)
		m.block(foot + Vector3(0.02, 0.29, 0.02), Vector3(0.11, 0.05, 0.11), &"light", Color([DecksPlan.CYAN, DecksPlan.MAGENTA, DecksPlan.MINT][k % 3], 0.4))
	# the chair: a foot, a seat, a tilted back, two arm rests
	var chair := m.at
	m.at = chair * Transform3D(Basis(Vector3.UP, deg_to_rad(24.0)), Vector3(-1.7, 0.0, -0.4))
	m.column(Vector3.ZERO, 0.3, 0.06, &"metal", StreetKit.STEEL)
	m.column(Vector3.ZERO, 0.07, 0.5, &"metal", StreetKit.STEEL)
	m.solid_box(Vector3(-0.32, 0.46, -0.3), Vector3(0.32, 0.6, 0.95), &"cloth", Color(0.05, 0.16, 0.19, 0.6))
	for side: float in [-1.0, 1.0]:
		m.box(Vector3(side * 0.42 - 0.07, 0.72, -0.2), Vector3(side * 0.42 + 0.07, 0.79, 0.45), &"cloth", Color(0.05, 0.16, 0.19, 0.6))
	var tilt := m.at
	m.at = tilt * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-32.0)), Vector3(0.0, 0.53, -0.28))
	m.box(Vector3(-0.3, 0.0, -0.07), Vector3(0.3, 0.85, 0.07), &"cloth", Color(0.05, 0.16, 0.19, 0.6))
	m.box(Vector3(-0.15, 0.9, -0.05), Vector3(0.15, 1.12, 0.07), &"cloth", Color(0.05, 0.16, 0.19, 0.6))
	m.at = chair
	var ring := PackedVector3Array()
	for k in 21:
		ring.append(Vector3(-1.7 + cos(TAU * k / 20.0) * 0.55, 2.55, -0.6 + sin(TAU * k / 20.0) * 0.55))
	m.bar(ring, 0.035, &"light", Color(Color.WHITE, 0.9), 6)
	m.bar(PackedVector3Array([Vector3(-1.7, 2.6, -1.15), Vector3(-1.7, HIGH, -1.15)]), 0.03, &"metal", StreetKit.STEEL)
	# the desk, with a screen that lists the slots
	m.solid_box(Vector3(1.2, 0.0, -0.5), Vector3(2.9, 1.0, 0.15), &"concrete", WHITE)
	m.box(Vector3(1.2, 0.12, 0.15), Vector3(2.9, 0.16, 0.17), &"light", Color(DecksPlan.CYAN, 0.5))
	_screen(Vector3(2.0, 1.0, -0.15), DecksPlan.CYAN)
	for x: float in [-2.2, 0.0, 2.2]:
		m.box(Vector3(x - 0.7, HIGH - 0.06, -2.2), Vector3(x + 0.7, HIGH - 0.02, 2.2), &"light", Color(COLD, 0.45))
	kit.lamp(Vector3(-1.6, 2.4, 0.3), COLD, 1.3, 7.0)
	kit.lamp(Vector3(1.8, 2.6, 0.8), COLD, 1.2, 7.0)
	kit.lamp(Vector3(0.0, 2.6, deep + 1.2), COLD, 1.2, 6.0)


## Steel and canvas, open to the drop: packs on hooks, hooks on pegs, a bench.
func _gear() -> void:
	var m := kit.mesher
	m.at = frames()[&"gear"]
	var half := WIDE / 2.0
	var deep := GEAR_DEEP / 2.0
	var rust := Color(0.27, 0.15, 0.09, 0.4)
	m.box(Vector3(-half, 0.0, -deep), Vector3(half, 0.03, deep), &"metal", Color(0.12, 0.115, 0.11, 0.4), Vector2.ZERO, ["y-"])
	_shell(half, deep, rust)
	for side: float in [-1.0, 1.0]:
		m.solid_box(Vector3(side * half - 0.06, 0.0, -deep), Vector3(side * half + 0.06, HIGH, deep - 1.2), &"metal", rust)
		m.solid_box(Vector3(side * half - 0.08, 0.0, deep - 0.16), Vector3(side * half + 0.08, HIGH, deep), &"metal", StreetKit.STEEL)
	# a wingsuit spread on the back wall
	var blue := Color(0.05, 0.22, 0.5, 0.4)
	var back := -deep + 0.12
	m.quad(Vector3(-0.35, 1.0, back), Vector3(0.35, 1.0, back), Vector3(0.28, 2.75, back), Vector3(-0.28, 2.75, back), &"cloth", blue * 1.3)
	for side: float in [-1.0, 1.0]:
		var a := Vector3(side * 0.28, 2.65, back)
		var b := Vector3(side * 0.33, 1.55, back)
		var c := Vector3(side * 1.45, 2.35, back)
		if side > 0.0:
			m.quad(b, c, c + Vector3(0, 0.14, 0), a, &"cloth", blue)
		else:
			m.quad(c, b, a, c + Vector3(0, 0.14, 0), &"cloth", blue)
	m.quad(Vector3(-0.75, 0.75, back), Vector3(0.75, 0.75, back), Vector3(0.33, 1.5, back), Vector3(-0.33, 1.5, back), &"cloth", blue)
	# packs on the left wall, as they look on a back
	for k in 3:
		var foot := Vector3(-half + 0.24, 1.35, -deep + 0.9 + k * 0.95)
		if k == 1:
			m.block(foot, Vector3(0.2, 0.5, 0.36), &"cloth", Color(0.55, 0.09, 0.06, 0.4))
			m.block(foot + Vector3(0.11, 0.2, 0), Vector3(0.03, 0.07, 0.28), &"cloth", Color(0.8, 0.75, 0.62, 0.4))
		else:
			m.block(foot, Vector3(0.16, 0.46, 0.2), &"cloth", blue)
			for side: float in [-1.0, 1.0]:
				m.column(foot + Vector3(0.02, -0.02, side * 0.17), 0.065, 0.5, &"metal", Color(0.12, 0.14, 0.2, 0.6), 10)
				m.column(foot + Vector3(0.02, -0.09, side * 0.17), 0.045, 0.07, &"metal", Color(0.7, 0.3, 0.05, 0.6), 10)
	# hooks with their lines on the right wall
	for k in 4:
		var at := Vector3(half - 0.16, 2.1, -deep + 0.7 + k * 0.62)
		m.block(at + Vector3(0, -0.45, 0), Vector3(0.09, 0.3, 0.12), &"metal", Color(0.14, 0.15, 0.18, 0.6))
		m.block(at + Vector3(0, -0.56, 0.02), Vector3(0.06, 0.1, 0.18), &"metal", Color(0.7, 0.3, 0.05, 0.6))
		for turn: float in [-0.5, 0.0, 0.5]:
			m.bar(PackedVector3Array([at + Vector3(0, -0.15, 0), at + Vector3(0, -0.02, turn * 0.16), at + Vector3(0, -0.08, turn * 0.26)]), 0.012, &"metal", StreetKit.STEEL, 5)
	# the bench, with a screen
	m.solid_box(Vector3(0.9, 0.0, -0.9), Vector3(2.7, 0.95, -0.2), &"cloth", Color(0.2, 0.13, 0.08, 0.4))
	m.box(Vector3(0.9, 0.2, -0.2), Vector3(2.7, 0.24, -0.18), &"light", Color(DecksPlan.AMBER, 0.5))
	_screen(Vector3(1.8, 0.95, -0.55), DecksPlan.AMBER)
	# a warning stripe on the floor toward the drop
	for k in 12:
		m.box(Vector3(-half + 0.2 + k * 0.6, 0.03, deep - 0.3), Vector3(-half + 0.5 + k * 0.6, 0.036, deep - 0.05), &"paint", Color(0.8, 0.5, 0.05, 0.6))
	for x: float in [-1.9, 1.9]:
		m.box(Vector3(x - 0.6, HIGH - 0.08, -0.05), Vector3(x + 0.6, HIGH - 0.02, 0.05), &"light", Color(DecksPlan.WARM, 0.6))
		kit.lamp(Vector3(x, 2.5, 0.2), DecksPlan.WARM, 1.9, 6.5)
	kit.lamp(Vector3(0.0, 2.7, deep + 1.0), DecksPlan.AMBER, 1.3, 6.0)


## The back wall, the roof, and the board that the name stands on.
func _shell(half: float, deep: float, tint: Color) -> void:
	var m := kit.mesher
	m.solid_box(Vector3(-half, 0.0, -deep - 0.12), Vector3(half, HIGH, -deep), &"concrete", tint)
	m.solid_box(Vector3(-half - 0.25, HIGH, -deep - 0.3), Vector3(half + 0.25, HIGH + 0.18, deep + 0.35), &"concrete", tint)
	m.box(Vector3(-1.9, HIGH + 0.18, deep + 0.05), Vector3(1.9, HIGH + 1.1, deep + 0.18), &"metal", StreetKit.DARK)
	m.box(Vector3(-half - 0.25, HIGH + 0.02, deep + 0.35), Vector3(half + 0.25, HIGH + 0.07, deep + 0.37), &"light", Color(COLD if tint == WHITE else DecksPlan.AMBER, 0.6))


## A tilted screen on a desk with lit lines, toward whoever comes in.
func _screen(foot: Vector3, colour: Color) -> void:
	var m := kit.mesher
	m.box(foot + Vector3(-0.03, 0.0, -0.03), foot + Vector3(0.03, 0.2, 0.03), &"metal", StreetKit.STEEL)
	m.box(foot + Vector3(-0.38, 0.18, -0.03), foot + Vector3(0.38, 0.68, 0.02), &"metal", StreetKit.DARK)
	for k in 5:
		m.box(foot + Vector3(-0.31, 0.58 - k * 0.08, 0.02), foot + Vector3(-0.31 + [0.5, 0.32, 0.58, 0.4, 0.24][k], 0.61 - k * 0.08, 0.025), &"light", Color(colour, 0.45))
