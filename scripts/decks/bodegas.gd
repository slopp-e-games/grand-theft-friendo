class_name Bodegas
extends RefCounted
## The two corner shops in the middle of the deck, at either end of its opening: coffee and bread at the north one,
## bottles and snacks at the south one. Owns: where they stand, what is in them, and what they hand over.

const WIDE := 7.4
const HIGH := 3.3
const DEEP := 5.0
const UP := DecksPlan.DECK + DecksPlan.CURB
const TILES := Color(0.33, 0.36, 0.31, 0.35)
const NORTH := {"name": "NIGHT MOTH", "sells": "COFFEE  BREAD  PASTRY", "z": -20.4, "toward": 1.0, "colour": DecksPlan.WARM,
	"wares": ["Black coffee", "A cinnamon knot", "Coffee with too much milk", "Half a loaf, still warm", "Yesterday's bun"]}
const SOUTH := {"name": "LOW TIDE", "sells": "BEER  WINE  SNACKS", "z": 39.8, "toward": -1.0, "colour": DecksPlan.MINT,
	"wares": ["A cold beer", "Plum wine in a paper bag", "Chili crisps", "Something green in a can", "Three oranges"]}

var kit: StreetKit
var stock: StoreStock


## Builds with `with`.
func _init(with: StreetKit) -> void:
	kit = with
	stock = StoreStock.new(with)


## Both of them.
func build() -> void:
	for shop: Dictionary in [NORTH, SOUTH]:
		_shell(shop)
		_counter(shop)
		_shelves(shop)
	kit.mesher.at = Transform3D.IDENTITY


## The middle of a shop's floor, facing out of its open side, toward the opening.
static func place_of(shop: Dictionary) -> Transform3D:
	return StreetKit.frame(Vector3(0, UP, shop["z"]), Vector3(0, 0, shop["toward"]))


## Who sells: behind the counter.
static func clerks() -> Array[Transform3D]:
	return [place_of(NORTH) * Transform3D(Basis(), Vector3(1.9, 0, -1.05)), place_of(SOUTH) * Transform3D(Basis(), Vector3(1.9, 0, -1.05))]


## The names over them, and where one is served.
static func furnish(parent: Node3D) -> void:
	for shop: Dictionary in [NORTH, SOUTH]:
		var place := place_of(shop)
		var spot := StoreSpot.in_box(&"", AABB(Vector3(-WIDE / 2.0 + 0.2, 0.0, -DEEP / 2.0), Vector3(WIDE - 0.4, 2.4, DEEP + 0.8)))
		spot.title = (shop["name"] as String).capitalize()
		spot.wares.assign(shop["wares"])
		spot.transform = place
		parent.add_child(spot)
		parent.add_child(StoreStock.words(shop["name"], place * Transform3D(Basis(), Vector3(0, HIGH + 0.74, DEEP / 2.0 + 0.24)), 0.7, shop["colour"] * 1.7))
		parent.add_child(StoreStock.words(shop["sells"], place * Transform3D(Basis(), Vector3(0, HIGH + 0.33, DEEP / 2.0 + 0.24)), 0.24, Color.WHITE * 1.2))


## Three tiled walls, a roof, and a striped awning over the open side.
func _shell(shop: Dictionary) -> void:
	var m := kit.mesher
	var glow: Color = shop["colour"]
	m.at = place_of(shop)
	var half := WIDE / 2.0
	var deep := DEEP / 2.0
	m.box(Vector3(-half, 0.0, -deep), Vector3(half, 0.02, deep), &"wet", Color(0.4, 0.38, 0.34, 0.35), Vector2.RIGHT, ["y-"])
	m.solid_box(Vector3(-half, 0.0, -deep - 0.12), Vector3(half, HIGH, -deep), &"concrete", TILES)
	m.solid_box(Vector3(-half - 0.2, HIGH, -deep - 0.3), Vector3(half + 0.2, HIGH + 0.15, deep + 0.3), &"concrete", TILES * 0.7)
	for side: float in [-1.0, 1.0]:
		m.solid_box(Vector3(side * half - 0.06, 0.0, -deep), Vector3(side * half + 0.06, HIGH, deep - 0.9), &"concrete", TILES)
		m.solid_box(Vector3(side * half - 0.07, 0.0, deep - 0.14), Vector3(side * half + 0.07, HIGH, deep), &"metal", StreetKit.STEEL)
	m.box(Vector3(-2.3, HIGH + 0.15, deep + 0.05), Vector3(2.3, HIGH + 1.15, deep + 0.2), &"metal", StreetKit.DARK)
	for k in 12:
		var x := -half + k * WIDE / 12.0
		var tint := Color(0.7, 0.66, 0.55, 0.3) if k % 2 else Color(glow * 0.45, 0.3)
		m.quad(Vector3(x, HIGH - 0.5, deep + 1.1), Vector3(x + WIDE / 12.0, HIGH - 0.5, deep + 1.1), Vector3(x + WIDE / 12.0, HIGH, deep + 0.25), Vector3(x, HIGH, deep + 0.25), &"cloth", tint)
		m.quad(Vector3(x + WIDE / 12.0, HIGH - 0.52, deep + 1.1), Vector3(x, HIGH - 0.52, deep + 1.1), Vector3(x, HIGH - 0.02, deep + 0.25), Vector3(x + WIDE / 12.0, HIGH - 0.02, deep + 0.25), &"cloth", tint)
	for x: float in [-1.9, 1.9]:
		m.box(Vector3(x - 0.7, HIGH - 0.06, -0.6), Vector3(x + 0.7, HIGH - 0.02, -0.45), &"light", Color(DecksPlan.WARM, 0.9))
		kit.lamp(Vector3(x, 2.5, 0.0), DecksPlan.WARM, 1.6, 5.5)
	kit.lamp(Vector3(0.0, 2.6, deep + 1.0), glow, 1.2, 6.0)


## A counter on the right: a glass case under it, the till, and what is asked for most.
func _counter(shop: Dictionary) -> void:
	var m := kit.mesher
	m.at = place_of(shop)
	m.solid_box(Vector3(0.9, 0.0, -0.5), Vector3(3.6, 0.35, 0.2), &"cloth", StoreStock.WOOD)
	m.solid(Vector3(0.9, 0.0, -0.5), Vector3(3.6, 1.0, 0.2))
	m.box(Vector3(0.9, 0.35, -0.5), Vector3(3.6, 0.96, -0.42), &"cloth", StoreStock.WOOD)
	m.box(Vector3(0.9, 0.96, -0.5), Vector3(3.6, 1.0, 0.22), &"metal", StreetKit.STEEL)
	m.box(Vector3(0.95, 0.92, 0.12), Vector3(3.55, 0.95, 0.15), &"light", Color(shop["colour"], 0.7))
	m.box(Vector3(0.9, 0.64, -0.42), Vector3(3.6, 0.66, 0.1), &"metal", StreetKit.STEEL)
	m.block(Vector3(1.25, 1.0, -0.2), Vector3(0.3, 0.2, 0.3), &"metal", StreetKit.DARK)
	m.block(Vector3(1.25, 1.2, -0.28), Vector3(0.28, 0.16, 0.03), &"light", Color(DecksPlan.CYAN, 0.3))
	for k in 22:
		var foot := Vector3(1.05 + (k % 11) * 0.235, 0.36 if k < 11 else 0.66, -0.05)
		if shop == NORTH:
			stock.loaf(foot, false)
		else:
			stock.can(foot, StoreStock.LABELS[k % 6])
	if shop == NORTH:
		# the coffee machine, cups stacked on it and beside it
		m.block(Vector3(2.6, 1.0, -0.22), Vector3(0.75, 0.42, 0.42), &"metal", Color(0.55, 0.56, 0.57, 0.8))
		m.block(Vector3(2.6, 1.02, 0.0), Vector3(0.6, 0.05, 0.16), &"metal", StreetKit.DARK)
		m.block(Vector3(2.6, 1.34, -0.005), Vector3(0.62, 0.05, 0.012), &"light", Color(DecksPlan.AMBER, 0.6))
		for k in 5:
			stock.cup(Vector3(2.36 + k * 0.12, 1.42, -0.2))
		for x: float in [2.48, 2.72]:
			m.column(Vector3(x, 1.18, 0.02), 0.022, 0.12, &"metal", StreetKit.STEEL, 8)
			stock.cup(Vector3(x, 1.07, 0.02))
		for k in 6:
			stock.cup(Vector3(1.65 + (k % 3) * 0.1, 1.0, -0.1 + (k / 3) * 0.12))
	else:
		for k in 8:
			stock.bottle(Vector3(1.75 + (k % 4) * 0.12, 1.0, -0.2 + (k / 4) * 0.13))
		for k in 10:
			m.column(Vector3(2.55 + (k % 5) * 0.11, 1.0 + (k / 5) * 0.07, -0.1 + (k / 5) * 0.03), 0.05, 0.085, &"cloth", Color(0.8, 0.35, 0.04, 0.4), 10)


## Shelves along the back, a lit fridge on the left, and baskets or crates by the way in.
func _shelves(shop: Dictionary) -> void:
	var m := kit.mesher
	var place := place_of(shop)
	var deep := DEEP / 2.0
	var labels := StoreStock.LABELS
	var pick := func() -> Color: return labels[kit.random.randi() % labels.size()]
	m.at = place * Transform3D(Basis(), Vector3(-1.9, 0, -deep))
	if shop == NORTH:
		stock.rack(3.3, 0.38, [0.3, 0.72, 1.14, 1.56], StoreStock.WOOD, DecksPlan.WARM, 0.2, func(foot: Vector3) -> void: stock.loaf(foot, false))
	else:
		stock.rack(3.3, 0.38, [0.3, 0.72, 1.14, 1.56], StoreStock.WOOD, DecksPlan.WARM, 0.12, stock.bottle)
	m.at = place * Transform3D(Basis(), Vector3(1.75, 0, -deep))
	stock.rack(3.6, 0.38, [0.3, 0.72, 1.14, 1.56], StoreStock.WOOD, DecksPlan.WARM, 0.18, func(foot: Vector3) -> void:
		if foot.y < 1.0:
			stock.bag(foot, pick.call())
		elif shop == NORTH:
			stock.carton(foot, Vector3(0.13, 0.24, 0.12), pick.call())
		else:
			stock.bottle(foot))
	m.at = place * StreetKit.frame(Vector3(-WIDE / 2.0 + 0.07, 0, -0.6), Vector3(1, 0, 0))
	stock.rack(1.9, 0.55, [0.25, 0.6, 0.95, 1.3, 1.65], StreetKit.DARK, Color(0.7, 0.9, 1.0), 0.085, func(foot: Vector3) -> void:
		stock.can(foot + Vector3(0, 0, 0.12), labels[int(foot.x * 3.0 + foot.y * 7.0 + 9.0) % 6]))
	# by the way in, on the left
	m.at = place
	for k in 3:
		var foot := Vector3(-3.1 + k * 0.62, 0.0, deep - 0.35)
		m.solid_box(foot + Vector3(-0.27, 0, -0.22), foot + Vector3(0.27, 0.5, 0.22), &"cloth", StoreStock.WOOD)
		for i in 12:
			var at := foot + Vector3(-0.19 + (i % 4) * 0.125, 0.48, -0.13 + (i / 4) * 0.13)
			if shop == NORTH:
				stock.loaf(at - Vector3(0, 0.1, 0), true)
			else:
				m.column(at, 0.055, 0.09, &"cloth", [Color(0.8, 0.35, 0.04, 0.4), Color(0.5, 0.05, 0.04, 0.5), Color(0.35, 0.5, 0.08, 0.4)][k], 10)
