class_name StoreStock
extends RefCounted
## What stands on the shelves of the Decks' stores, and the shelves. Everything stands on `foot` in the mesher's frame
## and is looked at from +Z. Owns: the shapes of the goods. No real brand among them.

const PALE := Color(0.72, 0.76, 0.78, 0.35)
const BLUE := Color(0.05, 0.22, 0.5, 0.4)
const ORANGE := Color(0.7, 0.3, 0.05, 0.6)
const WOOD := Color(0.24, 0.15, 0.085, 0.4)
const CRUST := Color(0.5, 0.27, 0.1, 0.3)
const GLASS: Array[Color] = [Color(0.03, 0.16, 0.07, 0.85), Color(0.3, 0.13, 0.03, 0.85), Color(0.55, 0.6, 0.6, 0.85), Color(0.25, 0.02, 0.05, 0.85), Color(0.04, 0.12, 0.3, 0.85)]
const LABELS: Array[Color] = [Color(0.75, 0.7, 0.55, 0.3), Color(0.7, 0.15, 0.1, 0.3), Color(0.1, 0.4, 0.45, 0.3), Color(0.75, 0.5, 0.1, 0.3), Color(0.1, 0.1, 0.12, 0.3), Color(0.35, 0.55, 0.2, 0.3)]

var m: BlockMesher
var random: RandomNumberGenerator


## Builds with `kit`.
func _init(kit: StreetKit) -> void:
	m = kit.mesher
	random = kit.random


## Shelves against a wall at z = 0, `wide` across the middle: a board at each of `rows`, lit from under the next one,
## and `put` called with the place of each thing, `apart` from the next.
func rack(wide: float, deep: float, rows: Array, tint: Color, glow: Color, apart: float, put: Callable) -> void:
	var half := wide / 2.0
	var top: float = rows[-1] + 0.62
	m.solid(Vector3(-half, 0, 0), Vector3(half, top, deep))
	m.box(Vector3(-half, 0, 0), Vector3(half, top, 0.03), &"cloth", tint * Color(0.6, 0.6, 0.6, 1.0))
	for side: float in [-half, half - 0.04]:
		m.box(Vector3(side, 0, 0), Vector3(side + 0.04, top, deep), &"cloth", tint)
	m.box(Vector3(-half, top - 0.04, 0), Vector3(half, top, deep), &"cloth", tint)
	for i in rows.size():
		var y: float = rows[i]
		m.box(Vector3(-half + 0.04, y - 0.04, 0.03), Vector3(half - 0.04, y, deep), &"cloth", tint)
		var over: float = (rows[i + 1] if i + 1 < rows.size() else top) - 0.045
		m.box(Vector3(-half + 0.06, over - 0.025, deep - 0.05), Vector3(half - 0.06, over, deep - 0.03), &"light", Color(glow, 0.55))
		var count := maxi(1, int((wide - 0.1) / apart))
		for k in count:
			put.call(Vector3((k + 0.5 - count / 2.0) * apart, y, deep * 0.52))


## A lower leg with a jet in its ankle: the Loft.
func loft(foot: Vector3) -> void:
	m.block(foot + Vector3(0, 0, 0.05), Vector3(0.1, 0.07, 0.25), &"metal", PALE)
	m.column(foot + Vector3(0, 0.07, -0.02), 0.05, 0.34, &"metal", PALE, 10)
	m.column(foot + Vector3(0, 0.1, -0.02), 0.075, 0.045, &"light", Color(DecksPlan.CYAN, 0.7), 12)
	m.column(foot + Vector3(0, 0.4, -0.02), 0.062, 0.06, &"metal", StreetKit.STEEL, 10)


## A forearm that throws threads: the Threadwrists.
func threadwrist(foot: Vector3) -> void:
	m.block(foot, Vector3(0.16, 0.03, 0.16), &"metal", StreetKit.DARK)
	m.bar(PackedVector3Array([foot + Vector3(0, 0.03, 0), foot + Vector3(0, 0.3, 0.02), foot + Vector3(0, 0.38, 0.07)]), 0.036, &"metal", PALE, 8)
	m.column(foot + Vector3(0, 0.2, 0.01), 0.058, 0.09, &"metal", StreetKit.DARK, 12)
	m.column(foot + Vector3(0, 0.235, 0.01), 0.062, 0.02, &"light", Color(DecksPlan.MAGENTA, 0.8), 12)
	for finger in 4:
		var at := foot + Vector3(-0.03 + finger * 0.02, 0.38, 0.07)
		m.bar(PackedVector3Array([at, at + Vector3(0, 0.08, 0.05)]), 0.009, &"metal", PALE, 5)


## A pair of eyes in a glass: the Paint Eyes.
func eyes(foot: Vector3, colour: Color) -> void:
	m.block(foot, Vector3(0.24, 0.1, 0.16), &"metal", StreetKit.DARK)
	for side: float in [-0.055, 0.055]:
		var at := foot + Vector3(side, 0.16, 0.0)
		for ring: Array in [[0.0, 0.045, 0.045], [0.043, 0.03, 0.006], [0.047, 0.014, 0.006]]:
			var tint: Color = Color(0.8, 0.8, 0.78, 0.7) if ring[0] == 0.0 else Color.BLACK if ring[1] < 0.02 else Color(colour, 0.8)
			m.bar(PackedVector3Array([at + Vector3(0, 0, ring[0] - ring[2]), at + Vector3(0, 0, ring[0] + ring[2])]), ring[1], &"light" if ring[1] == 0.03 else &"cloth", tint, 12)


## Two jets and folded wings.
func wingpack(foot: Vector3) -> void:
	m.block(foot + Vector3(0, 0.06, 0), Vector3(0.2, 0.44, 0.15), &"cloth", BLUE)
	for side: float in [-1.0, 1.0]:
		m.column(foot + Vector3(side * 0.16, 0.06, 0.02), 0.062, 0.46, &"metal", Color(0.12, 0.14, 0.2, 0.6), 10)
		m.column(foot + Vector3(side * 0.16, 0.0, 0.02), 0.045, 0.06, &"metal", ORANGE, 10)
		m.quad(foot + Vector3(side * 0.23, 0.1, 0.0) - Vector3(0.015, 0, 0), foot + Vector3(side * 0.23, 0.1, 0.0) + Vector3(0.015, 0, 0), foot + Vector3(side * 0.3, 0.6, 0.0) + Vector3(0.03, 0, 0), foot + Vector3(side * 0.3, 0.6, 0.0) - Vector3(0.03, 0, 0), &"cloth", BLUE * 1.5)


## A parachute in its pack.
func parachute(foot: Vector3, tint := Color(0.55, 0.09, 0.06, 0.4)) -> void:
	m.block(foot, Vector3(0.34, 0.44, 0.17), &"cloth", tint)
	m.block(foot + Vector3(0, 0.27, 0.09), Vector3(0.26, 0.07, 0.03), &"cloth", Color(0.8, 0.75, 0.62, 0.4))
	m.block(foot + Vector3(0.1, 0.1, 0.09), Vector3(0.05, 0.09, 0.03), &"metal", ORANGE)


## A hook with its line and its grip, hanging down from `at`.
func grapple(at: Vector3) -> void:
	m.block(at + Vector3(0, -0.45, 0), Vector3(0.12, 0.3, 0.09), &"metal", Color(0.14, 0.15, 0.18, 0.6))
	m.block(at + Vector3(0, -0.56, 0), Vector3(0.18, 0.1, 0.06), &"metal", ORANGE)
	for turn: float in [-0.5, 0.0, 0.5]:
		m.bar(PackedVector3Array([at + Vector3(0, -0.15, 0), at + Vector3(turn * 0.16, -0.02, 0), at + Vector3(turn * 0.26, -0.08, 0)]), 0.012, &"metal", StreetKit.STEEL, 5)


## A box with a stripe, as things are sold in.
func carton(foot: Vector3, size: Vector3, tint: Color) -> void:
	m.block(foot, size, &"cloth", tint)
	m.block(foot + Vector3(0, size.y * 0.55, size.z / 2.0), Vector3(size.x * 0.96, size.y * 0.2, 0.006), &"cloth", Color(0.8, 0.78, 0.7, 0.3))


## A figure to wear things, as shop windows have: legs, a body, a head.
func dummy(foot: Vector3) -> void:
	m.column(foot, 0.26, 0.05, &"metal", StreetKit.STEEL)
	for side: float in [-1.0, 1.0]:
		m.bar(PackedVector3Array([foot + Vector3(side * 0.12, 0.05, 0), foot + Vector3(side * 0.09, 0.9, 0)]), 0.075, &"cloth", StreetKit.DARK, 10)
		m.bar(PackedVector3Array([foot + Vector3(side * 0.2, 1.42, 0), foot + Vector3(side * 0.33, 1.12, 0.02), foot + Vector3(side * 0.3, 0.85, 0.1)]), 0.05, &"cloth", StreetKit.DARK, 8)
	m.block(foot + Vector3(0, 0.88, 0), Vector3(0.32, 0.6, 0.2), &"cloth", StreetKit.DARK)
	m.column(foot + Vector3(0, 1.48, 0), 0.05, 0.1, &"cloth", PALE, 10)
	m.column(foot + Vector3(0, 1.56, 0), 0.095, 0.23, &"cloth", PALE, 12)
	m.solid(foot + Vector3(-0.35, 0, -0.25), foot + Vector3(0.35, 1.8, 0.25))


## A bottle with a label.
func bottle(foot: Vector3) -> void:
	var tint := GLASS[random.randi() % GLASS.size()]
	var tall := random.randf_range(0.2, 0.25)
	m.column(foot, 0.036, tall, &"metal", tint, 8)
	m.column(foot + Vector3(0, tall, 0), 0.014, 0.09, &"metal", tint, 6)
	m.column(foot + Vector3(0, 0.05, 0), 0.038, 0.09, &"cloth", LABELS[random.randi() % LABELS.size()], 8)


## A can or a small bottle of something cold.
func can(foot: Vector3, tint: Color) -> void:
	m.column(foot, 0.033, 0.13, &"metal", tint, 8)
	m.column(foot + Vector3(0, 0.05, 0), 0.034, 0.03, &"cloth", Color(0.8, 0.8, 0.75, 0.3), 8)


## A long loaf standing in a basket, or a round one lying.
func loaf(foot: Vector3, long: bool) -> void:
	var tint := CRUST * random.randf_range(0.75, 1.25)
	if long:
		m.bar(PackedVector3Array([foot, foot + Vector3(random.randf_range(-0.06, 0.06), 0.58, -0.05)]), 0.036, &"cloth", tint, 8)
	else:
		m.column(foot, 0.085, 0.035, &"cloth", tint, 10)
		m.column(foot + Vector3(0, 0.035, 0), 0.06, 0.025, &"cloth", tint * 1.15, 10)


## A paper cup with a lid.
func cup(foot: Vector3) -> void:
	m.column(foot, 0.036, 0.1, &"cloth", Color(0.7, 0.66, 0.58, 0.3), 8)
	m.column(foot + Vector3(0, 0.035, 0), 0.038, 0.035, &"cloth", Color(0.3, 0.16, 0.08, 0.3), 8)
	m.column(foot + Vector3(0, 0.1, 0), 0.039, 0.012, &"cloth", StreetKit.DARK, 8)


## A bag of something salty.
func bag(foot: Vector3, tint: Color) -> void:
	m.block(foot, Vector3(0.15, 0.22, 0.07), &"cloth", tint)
	m.block(foot + Vector3(0, 0.07, 0.036), Vector3(0.1, 0.08, 0.004), &"cloth", Color(0.85, 0.8, 0.65, 0.3))


## A tilted screen on a desk with lit lines, toward whoever comes in.
func screen(foot: Vector3, colour: Color) -> void:
	m.box(foot + Vector3(-0.03, 0.0, -0.03), foot + Vector3(0.03, 0.2, 0.03), &"metal", StreetKit.STEEL)
	m.box(foot + Vector3(-0.38, 0.18, -0.03), foot + Vector3(0.38, 0.68, 0.02), &"metal", StreetKit.DARK)
	for k in 5:
		m.box(foot + Vector3(-0.31, 0.58 - k * 0.08, 0.02), foot + Vector3(-0.31 + [0.5, 0.32, 0.58, 0.4, 0.24][k], 0.61 - k * 0.08, 0.025), &"light", Color(colour, 0.45))


## Lit words in the world, `high` metres a line.
static func words(text: String, place: Transform3D, high: float, colour: Color) -> Label3D:
	var made := Label3D.new()
	made.text = text
	made.font_size = 96
	made.pixel_size = high / 96.0
	made.outline_size = 0
	made.modulate = colour
	made.transform = place
	return made
