class_name FastRoad
extends RefCounted
## The fast road over the deck, the Coil that joins all three levels, and the stairs up from the deck.
## Owns: where they touch, and the lamps, pillars and boards along the fast road.

const LANES := 6
const PILLARS: Array[int] = [2, 4, 6, 8, 10, 12, 18, 24, 31, 38, 44, 48, 52, 56]

var kit: StreetKit


## Builds with `with`.
func _init(with: StreetKit) -> void:
	kit = with


## All of it.
func build() -> void:
	_road()
	_coil()
	_stair_tower()


## The road itself, with what stands along it.
func _road() -> void:
	var m := kit.mesher
	m.at = Transform3D.IDENTITY
	var line := DecksPlan.fast_line()
	var road := DeckRoad.new()
	road.width = DecksPlan.FAST_WIDTH
	road.thick = 1.6
	road.lanes = LANES
	road.glow_strength = 0.32
	# the wall is open where the Coil comes in on the left and the stairs on the right
	var fine := _finer(line)
	road.is_open = func(index: int, right: bool) -> bool:
		var middle := (fine[index] + fine[index + 1]) / 2.0
		if right:
			return absf(middle.x - DecksPlan.FAST_STAIR.x) < 1.6 and middle.z < -40.0
		return absf(middle.x - DecksPlan.COIL.x) < 6.0 and middle.z < -60.0
	road.build(m, fine)
	for index in PILLARS:
		var top := line[mini(index, line.size() - 1)]
		m.at = StreetKit.frame(Vector3(top.x, 0, top.z), DeckRoad.right_of(line, mini(index, line.size() - 1)))
		for side: float in [-9.2, 9.2]:
			m.solid_box(Vector3(-0.9, DecksPlan.DECK, side - 0.9), Vector3(0.9, DecksPlan.FAST - 2.6, side + 0.9), &"concrete", Color(0.25, 0.25, 0.25, 0.2), Vector2.ZERO, ["y-", "y+"])
		m.box(Vector3(-1.1, DecksPlan.FAST - 3.4, -10.4), Vector3(1.1, DecksPlan.FAST - 1.6, 10.4), &"concrete", Color(0.25, 0.25, 0.25, 0.2))
		m.at = Transform3D.IDENTITY
	var along := 0.0
	for i in fine.size() - 1:
		along += fine[i].distance_to(fine[i + 1])
		if along < 34.0:
			continue
		along = 0.0
		_lamp_post(fine, i)
	for index in [5, 26, 42]:
		_board(line, index)
	_underside(line)


## What one sees of it from the deck: girders along it, ribs across, and strips of light where the streets are.
func _underside(line: PackedVector3Array) -> void:
	var m := kit.mesher
	var low := DecksPlan.FAST - 1.6
	for i in range(4, 34):
		var length := line[i].distance_to(line[i + 1])
		var way := line[i].direction_to(line[i + 1])
		m.at = StreetKit.frame(Vector3(line[i].x, low, line[i].z), way)
		for x: float in [-8.0, -2.7, 2.7, 8.0]:
			m.box(Vector3(x - 0.35, -0.9, -0.2), Vector3(x + 0.35, 0, length + 0.2), &"concrete", Color(0.2, 0.2, 0.2, 0.2), Vector2.ZERO, ["y+"])
		var ribs := maxi(1, roundi(length / 6.0))
		for k in ribs:
			m.box(Vector3(-11.2, -0.5, k * length / ribs - 0.15), Vector3(11.2, 0, k * length / ribs + 0.15), &"concrete", Color(0.17, 0.17, 0.17, 0.2), Vector2.ZERO, ["y+"])
		if i in [9, 11, 12, 13, 14, 16, 18, 20]:
			for x: float in [-5.3, 5.3]:
				var middle := Vector3(x, -0.55, length / 2.0)
				m.box(middle - Vector3(0.1, 0.05, 1.6), middle + Vector3(0.1, 0.05, 1.6), &"light", Color(DecksPlan.AMBER.lerp(Color.WHITE, 0.2), 0.6))
				kit.lamp(middle + Vector3.DOWN * 1.5, DecksPlan.AMBER, 2.6, 17.0)
	m.at = Transform3D.IDENTITY


## More points on the straight parts, so that a gap in the wall is as wide as what comes in.
func _finer(line: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in line.size() - 1:
		var pieces := maxi(1, roundi(line[i].distance_to(line[i + 1]) / 1.5)) if absf(line[i].x) < 45.0 and line[i].z < 0.0 else 1
		for k in pieces:
			out.append(line[i].lerp(line[i + 1], float(k) / pieces))
	out.append(line[-1])
	return out


## A lamp post in the middle with an arm over either side.
func _lamp_post(line: PackedVector3Array, index: int) -> void:
	var m := kit.mesher
	m.at = StreetKit.frame(line[index], DeckRoad.right_of(line, index))
	m.box(Vector3(-0.1, 0, -0.1), Vector3(0.1, 8.5, 0.1), &"metal", StreetKit.STEEL)
	m.box(Vector3(-0.08, 8.4, -4.2), Vector3(0.08, 8.55, 4.2), &"metal", StreetKit.STEEL)
	for side: float in [-1.0, 1.0]:
		m.box(Vector3(-0.16, 8.3, side * 4.2), Vector3(0.16, 8.4, side * 2.0), &"light", Color(1.0, 0.72, 0.42, 0.9))
		kit.lamp(Vector3(0, 7.6, side * 4.0), Color(1.0, 0.78, 0.55), 2.4, 17.0)
	m.at = Transform3D.IDENTITY


## A frame over the road with boards that nobody can read.
func _board(line: PackedVector3Array, index: int) -> void:
	var m := kit.mesher
	m.at = StreetKit.frame(line[index], -Vector3.UP.cross(DeckRoad.right_of(line, index)))
	var half := DecksPlan.FAST_WIDTH / 2.0 + 0.6
	for x: float in [-half, half]:
		m.box(Vector3(x - 0.2, -1.5, -0.2), Vector3(x + 0.2, 7.6, 0.2), &"metal", StreetKit.STEEL)
	m.box(Vector3(-half, 6.9, -0.15), Vector3(half, 7.6, 0.15), &"metal", StreetKit.STEEL)
	for x: float in [-6.0, 6.0]:
		kit.sign_board(Vector3(x, 6.4, 0.35), Vector2(7.2, 1.8), false, 0.8, false)
	m.at = Transform3D.IDENTITY


## The spiral, its core, and the level pieces where it meets the deck and the fast road.
func _coil() -> void:
	var m := kit.mesher
	m.at = Transform3D.IDENTITY
	var line := DecksPlan.coil_line()
	var road := DeckRoad.new()
	road.width = DecksPlan.COIL_WIDTH
	road.thick = 0.7
	road.glow = DecksPlan.MINT
	road.glow_strength = 0.42
	road.is_open = func(index: int, right: bool) -> bool:
		var turns := DecksPlan.COIL_TURNS * (index + 0.5) / (line.size() - 1)
		# the outside is on the right hand; open for a few metres at each level, and at the very bottom
		return right and absf(turns - 2.0 * roundf(turns / 2.0)) < 0.078
	road.build(m, line)
	# from the ring's outer edge to the straight edge of the deck, and of the fast road
	var ring := DecksPlan.COIL_RADIUS + DecksPlan.COIL_WIDTH / 2.0
	for level: Array in [[DecksPlan.DECK, DecksPlan.COIL_HOLE.end.y], [DecksPlan.FAST, DecksPlan.FAST_Z - DecksPlan.FAST_WIDTH / 2.0]]:
		for i in range(-6, 6):
			var a := i * 0.0785
			var b := (i + 1) * 0.0785
			var from := Vector3(DecksPlan.COIL.x + sin(a) * ring, level[0], DecksPlan.COIL.y + cos(a) * ring)
			var to := Vector3(DecksPlan.COIL.x + sin(b) * ring, level[0], DecksPlan.COIL.y + cos(b) * ring)
			var from_edge := Vector3(from.x, level[0], level[1])
			var to_edge := Vector3(to.x, level[0], level[1])
			m.quad(from_edge, to_edge, to, from, &"wet", Color(0.085, 0.088, 0.095, 0.66))
			m.solid_quad(from_edge, to_edge, to, from)
			var drop := Vector3.DOWN * 0.7
			m.quad(from + drop, to + drop, to_edge + drop, from_edge + drop, &"concrete", StreetKit.CONCRETE)
	# the top of the ring ends here: close it off
	m.at = StreetKit.frame(line[-1], line[-2].direction_to(line[-1]) * Vector3(1, 0, 1))
	m.solid_box(Vector3(-3.5, -0.7, 0), Vector3(3.5, 1.0, 0.3), &"concrete", StreetKit.CONCRETE)
	m.at = Transform3D.IDENTITY
	var foot := Vector3(DecksPlan.COIL.x, 0, DecksPlan.COIL.y)
	m.column(foot, 2.6, DecksPlan.FAST + 9.0, &"concrete", Color(0.2, 0.2, 0.2, 0.25), 28)
	for k in 4:
		m.at = Transform3D(Basis(Vector3.UP, k * PI / 4.0), foot)
		m.solid(Vector3(-2.5, 0, -1.04), Vector3(2.5, DecksPlan.FAST + 9.0, 1.04))
	m.at = Transform3D.IDENTITY
	for k in 9:
		m.column(foot + Vector3.UP * (2.5 + k * 4.0), 2.68, 0.22, &"light", Color(DecksPlan.MINT, 0.3), 28)
	for k in range(1, 9):
		# a pair of arms from the core under every half turn
		var angle := k * PI
		var under := DecksPlan.coil_height(k * 0.5) - 0.7
		var arm := Vector3(sin(angle), 0, cos(angle))
		m.at = StreetKit.frame(foot + Vector3.UP * (under - 0.8), arm)
		m.box(Vector3(-0.45, 0, 2.0), Vector3(0.45, 0.8, DecksPlan.COIL_RADIUS + 2.8), &"concrete", Color(0.22, 0.22, 0.22, 0.2))
		m.at = Transform3D.IDENTITY
		kit.lamp(foot + arm * 6.5 + Vector3.UP * (under + 2.6), DecksPlan.MINT, 1.9, 14.0)


## A steel stair tower beside the fast road: four flights from the deck, and a bridge through the wall.
func _stair_tower() -> void:
	var m := kit.mesher
	m.at = Transform3D.IDENTITY
	var steps := 20
	var rise := DecksPlan.STEP / (steps * 4.0)
	var going := 0.28
	var run := steps * going
	var x := DecksPlan.FAST_STAIR.x - run / 2.0
	var z := DecksPlan.FAST_STAIR.y
	var wide := 1.4
	var y := DecksPlan.DECK
	for flight in 4:
		var out := flight % 2 == 0
		var lane := z + (wide + 0.15) * (0.5 if out else -0.5)
		kit.stairs(Vector3(x if out else x + run, y, lane), Vector3.RIGHT if out else Vector3.LEFT, steps, rise, going, wide)
		y += steps * rise
		var low := x + run if out else x - 1.5
		m.solid_box(Vector3(low, y - 0.12, z - wide - 0.2), Vector3(low + 1.5, y, z + wide + 0.2), &"metal", StreetKit.STEEL)
		kit.rail(PackedVector3Array([Vector3(low + (1.5 if out else 0.0), y, z - wide - 0.2), Vector3(low + (1.5 if out else 0.0), y, z + wide + 0.2)]))
		m.box(Vector3(low + 0.4, y + 2.6, z - 0.05), Vector3(low + 1.1, y + 2.68, z + 0.05), &"light", Color(DecksPlan.CYAN, 0.5))
		if flight < 3:
			kit.lamp(Vector3(low + 0.75, y + 2.3, z), DecksPlan.CYAN, 1.2, 7.0)
	# the last landing is at the west end; walk back east along the wall to the gap in it
	var edge := DecksPlan.FAST_Z + DecksPlan.FAST_WIDTH / 2.0
	var gap := DecksPlan.FAST_STAIR.x
	m.solid_box(Vector3(x - 1.5, y - 0.12, edge - 0.05), Vector3(gap + 1.6, y, z - wide - 0.1), &"metal", StreetKit.STEEL)
	kit.rail(PackedVector3Array([Vector3(x, y, z - wide - 0.12), Vector3(gap + 1.6, y, z - wide - 0.12), Vector3(gap + 1.6, y, edge + 0.1)]))
	kit.rail(PackedVector3Array([Vector3(x - 1.5, y, z + wide + 0.2), Vector3(x - 1.5, y, edge + 0.1)]))
	for corner: Vector2 in [Vector2(x - 1.5, z - wide - 0.2), Vector2(x + run + 1.5, z - wide - 0.2), Vector2(x - 1.5, z + wide + 0.2), Vector2(x + run + 1.5, z + wide + 0.2)]:
		m.solid_box(Vector3(corner.x - 0.1, DecksPlan.DECK, corner.y - 0.1), Vector3(corner.x + 0.1, y + 3.0, corner.y + 0.1), &"metal", StreetKit.STEEL)
	m.at = StreetKit.frame(Vector3(gap, DecksPlan.DECK, z + wide + 0.5), Vector3(0, 0, 1))
	kit.sign_board(Vector3(0, 4.2, 0.1), Vector2(3.2, 0.8), false, 1.0)
	m.at = Transform3D.IDENTITY
