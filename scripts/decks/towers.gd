class_name Towers
extends RefCounted
## The buildings on the deck: tiers with ribs, belts and boxes bolted on, gear on the roof and big signs, and the
## plain ones of the skyline, all solid up to the top: one can fly here. Owns: how a tower is put together from its parts.

const GRID: Array[Vector2] = [Vector2(3.2, 3.5), Vector2(9.6, 3.5), Vector2(2.0, 3.5), Vector2(4.8, 7.0)]  ## of facade.gdshader's kinds
const STONE: Array[Color] = [Color(0.17, 0.185, 0.21), Color(0.2, 0.195, 0.19), Color(0.13, 0.155, 0.19), Color(0.19, 0.17, 0.165)]
const CAP := 1.1  ## metres of roof over the topmost windows
const RED := Color(1.0, 0.07, 0.04, 0.6)

var kit: StreetKit


## Builds with `with`.
func _init(with: StreetKit) -> void:
	kit = with


## A tower standing on `foot`, about `size` across and deep and high. `detail` 0 to 1 is how much is put on it,
## `signs` how likely a big sign is, `lift` the metres left free at the bottom, for shops.
func tower(foot: Vector3, size: Vector3, detail: float, signs: float, lift := 0.0) -> void:
	var m := kit.mesher
	var r := kit.random
	m.at = Transform3D(Basis(), foot)
	var style := r.randi() % GRID.size()
	var grid := GRID[style]
	var tint: Color = kit.pick(STONE)
	tint = tint * r.randf_range(0.6, 1.15)
	tint.a = r.randf_range(0.34, 0.8)
	var dark := Color(tint.r * 0.5, tint.g * 0.5, tint.b * 0.5, 0.25)
	var wide := roundf(size.x / grid.x) * grid.x
	var deep := roundf(size.z / grid.x) * grid.x
	var tiers := 1 if size.y < 45.0 else r.randi_range(1, 3)
	var y := lift
	var middle := Vector2.ZERO
	for tier in tiers:
		var left := size.y - y
		var high := left if tier == tiers - 1 else left * r.randf_range(0.45, 0.7)
		high = maxf(roundf(high / grid.y), 1.0) * grid.y
		var low := Vector3(middle.x - wide / 2.0, y, middle.y - deep / 2.0)
		var top := Vector3(middle.x + wide / 2.0, y + high, middle.y + deep / 2.0)
		m.box(low, top, &"facade", tint, Vector2(style, r.randi() % 400), ["y+", "y-"])
		m.solid(low, top)
		m.solid_box(Vector3(low.x - 0.5, top.y - 0.6, low.z - 0.5), Vector3(top.x + 0.5, top.y + CAP, top.z + 0.5), &"concrete", dark, Vector2.ZERO, ["y-"] if y > 60.0 else [])
		if detail > 0.2:
			_trim(low, top, grid, dark, detail)
		y += high
		if tier < tiers - 1:
			var next := Vector2(roundf(wide * r.randf_range(0.6, 0.85) / grid.x), roundf(deep * r.randf_range(0.6, 0.85) / grid.x)) * grid.x
			middle += Vector2(r.randf_range(-1, 1) * (wide - next.x), r.randf_range(-1, 1) * (deep - next.y)) / 2.0
			wide = next.x
			deep = next.y
	for k in r.randi_range(1, 4):
		var gear := Vector3(r.randf_range(2.5, wide * 0.4), r.randf_range(2.0, 6.0), r.randf_range(2.5, deep * 0.4))
		var at := Vector3(middle.x + r.randf_range(-0.3, 0.3) * wide, y, middle.y + r.randf_range(-0.3, 0.3) * deep)
		m.solid_box(at - Vector3(gear.x, 0, gear.z) / 2.0, at + Vector3(gear.x / 2.0, gear.y, gear.z / 2.0), &"concrete", dark)
	if r.randf() < 0.6:
		var mast := r.randf_range(9.0, 10.0 + size.y * 0.15)
		m.block(Vector3(middle.x, y, middle.y), Vector3(0.5, mast, 0.5), &"metal", StreetKit.DARK)
		m.block(Vector3(middle.x, y + mast, middle.y), Vector3(0.9, 0.9, 0.9), &"light", RED)
	for k in 2:
		if r.randf() < signs:
			_big_sign(size)
	m.at = Transform3D.IDENTITY


## Ribs up a tier, belts around it, and boxes stuck to its sides.
func _trim(low: Vector3, top: Vector3, grid: Vector2, dark: Color, detail: float) -> void:
	var m := kit.mesher
	var r := kit.random
	var high := top.y - low.y
	var spacing := grid.x * r.randi_range(2, 4)
	for side: float in [low.z, top.z]:
		var x := low.x
		while x <= top.x + 0.1:
			m.solid_box(Vector3(x - 0.3, low.y, side - 0.55), Vector3(x + 0.3, top.y, side + 0.55), &"concrete", dark, Vector2.ZERO, ["y-", "y+"])
			x += spacing
	for side: float in [low.x, top.x]:
		var z := low.z
		while z <= top.z + 0.1:
			m.solid_box(Vector3(side - 0.55, low.y, z - 0.3), Vector3(side + 0.55, top.y, z + 0.3), &"concrete", dark, Vector2.ZERO, ["y-", "y+"])
			z += spacing
	for k in r.randi_range(1, 3):
		var y := low.y + grid.y * r.randi_range(1, maxi(1, int(high / grid.y) - 1))
		m.solid_box(Vector3(low.x - 0.65, y - 0.5, low.z - 0.65), Vector3(top.x + 0.65, y + 0.5, top.z + 0.65), &"concrete", dark)
	for k in int(detail * (top.x - low.x + top.z - low.z) * minf(high, 70.0) / 320.0):
		var box := Vector3(r.randf_range(1.0, 3.6), kit.pick([1.2, 1.2, 2.4, 3.1]), r.randf_range(0.8, 1.9))
		var y := low.y + grid.y * r.randi_range(0, maxi(1, int(minf(high, 70.0) / grid.y) - 2))
		var tint := dark if r.randf() < 0.7 else Color(0.2, 0.19, 0.17, 0.3)
		if r.randf() < 0.5:
			var x := r.randf_range(low.x + 2.0, top.x - 2.0)
			var side: float = kit.pick([low.z, top.z])
			m.solid_box(Vector3(x - box.x / 2.0, y, side - box.z), Vector3(x + box.x / 2.0, y + box.y, side + box.z), &"metal", tint)
		else:
			var z := r.randf_range(low.z + 2.0, top.z - 2.0)
			var side: float = kit.pick([low.x, top.x])
			m.solid_box(Vector3(side - box.z, y, z - box.x / 2.0), Vector3(side + box.z, y + box.y, z + box.x / 2.0), &"metal", tint)


## A sign as big as a few floors on one of the four sides.
func _big_sign(size: Vector3) -> void:
	var m := kit.mesher
	var foot := m.at
	var toward: Vector3 = kit.pick([Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD])
	var half := size.x / 2.0 if toward.x != 0.0 else size.z / 2.0
	var across := size.z if toward.x != 0.0 else size.x
	var shape: Vector2 = kit.pick([Vector2(4.0, 16.0), Vector2(5.0, 20.0), Vector2(14.0, 3.5), Vector2(18.0, 4.5)])
	if shape.x > across * 0.8:
		shape = Vector2(4.0, 16.0)
	if shape.y > size.y * 0.6:
		return
	m.at = foot * StreetKit.frame(toward * (half + 0.9) + Vector3.UP * kit.random.randf_range(0.2, 0.55) * minf(size.y, 90.0), toward)
	kit.sign_board(Vector3(kit.random.randf_range(-0.3, 0.3) * (across - shape.x), shape.y / 2.0 + 2.0, 0), shape, false, 0.75, false)
	m.at = foot


## The city around the block, as far as one can see: plain towers on a loose grid, tallest to the north and where
## the fast road goes on south, none in its way.
func skyline(keep_out: Rect2, reach: float) -> void:
	var r := kit.random
	var step := 62.0
	var count := int(reach / step)
	for i in range(-count, count + 1):
		for j in range(-count, count + 1):
			var place := Vector2(i, j) * step + Vector2(r.randf_range(-7, 7), r.randf_range(-7, 7))
			var size := Vector3(r.randf_range(26, 44), 0, r.randf_range(26, 44))
			if keep_out.grow(24.0).has_point(place) or DecksPlan.from_fast(place) < 40.0 or place.length() > reach or r.randf() < 0.06:
				continue
			var peak := maxf(exp(-(place - Vector2(-30.0, -330.0)).length_squared() / 48000.0), 0.7 * exp(-(place - Vector2(150.0, 430.0)).length_squared() / 26000.0))
			size.y = r.randf_range(28, 85) + peak * r.randf_range(90, 260)
			tower(Vector3(place.x, DecksPlan.DECK, place.y), size, 0.3 if place.length() < 260.0 else 0.0, 0.75 if place.length() < 330.0 else 0.2)
