class_name OldStreet
extends RefCounted
## The covered old street and its cross street, the alley with the stairs up, and the yard that the Coil starts in.
## Owns: where the shops, stalls, columns, pipes and lights under the deck stand.

const ROAD := Color(0.095, 0.09, 0.086, 0.66)
const WALK := Color(0.19, 0.18, 0.17, 0.45)
const CEILING := DecksPlan.DECK - DecksPlan.DECK_THICK
const FLOORS := 3
const TUNNEL_HIGH := 5.2

var kit: StreetKit
var stalls: Array[Transform3D] = []  ## for the people who stand at them


## Builds everything with `with`.
func _init(with: StreetKit) -> void:
	kit = with


## The whole level.
func build() -> void:
	_ground()
	for side: float in [-1.0, 1.0]:
		_row(Vector3(side * DecksPlan.OLD_WALL, 0, DecksPlan.OLD_SOUTH), Vector3(side * DecksPlan.OLD_WALL, 0, DecksPlan.OLD_NORTH), Vector3(-side, 0, 0))
		_row(Vector3(side * DecksPlan.CROSS_END, 0, DecksPlan.CROSS.y), Vector3(side * DecksPlan.OLD_WALL, 0, DecksPlan.CROSS.y), Vector3(0, 0, -1))
		_row(Vector3(side * DecksPlan.CROSS_END, 0, DecksPlan.CROSS.x), Vector3(side * 21.0, 0, DecksPlan.CROSS.x), Vector3(0, 0, 1))
	_yard()
	_alley()
	_ceiling()
	_stalls()
	_pipes()
	_cables()
	_tunnel(StreetKit.frame(Vector3(0, 0, DecksPlan.OLD_SOUTH), Vector3(0, 0, -1)), DecksPlan.OLD_WALL)
	for side: float in [-1.0, 1.0]:
		_tunnel(StreetKit.frame(Vector3(side * DecksPlan.CROSS_END, 0, (DecksPlan.CROSS.x + DecksPlan.CROSS.y) / 2.0), Vector3(-side, 0, 0)), (DecksPlan.CROSS.y - DecksPlan.CROSS.x) / 2.0)


## Road, curbs and sidewalks.
func _ground() -> void:
	var m := kit.mesher
	m.at = Transform3D.IDENTITY
	var far := DecksPlan.CROSS_END + DecksPlan.TUNNEL
	var south := DecksPlan.OLD_SOUTH + DecksPlan.TUNNEL
	m.solid_box(Vector3(-DecksPlan.OLD_WALL, -0.5, DecksPlan.CROSS.y), Vector3(DecksPlan.OLD_WALL, 0, south), &"wet", ROAD, Vector2.ZERO, ["x-", "x+", "z-", "z+", "y-"])
	m.solid_box(Vector3(-far, -0.5, DecksPlan.CROSS.x), Vector3(far, 0, DecksPlan.CROSS.y), &"wet", ROAD, Vector2.ZERO, ["x-", "x+", "z-", "z+", "y-"])
	m.solid_box(Vector3(-21, -0.5, -121), Vector3(21, 0, DecksPlan.CROSS.x), &"wet", Color(0.075, 0.075, 0.075, 0.55), Vector2.RIGHT, ["x-", "x+", "z-", "z+", "y-"])
	for side: float in [-1.0, 1.0]:
		m.solid_box(Vector3(side * DecksPlan.OLD_CURB, -0.1, DecksPlan.CROSS.y + 3.0), Vector3(side * (DecksPlan.OLD_WALL + 0.3), DecksPlan.CURB, south), &"wet", WALK, Vector2.RIGHT, ["y-"])
		m.solid_box(Vector3(side * DecksPlan.OLD_WALL, -0.1, DecksPlan.CROSS.y - 2.6), Vector3(side * far, DecksPlan.CURB, DecksPlan.CROSS.y + 0.3), &"wet", WALK, Vector2.RIGHT, ["y-"])
		m.solid_box(Vector3(side * 21.0, -0.1, DecksPlan.CROSS.x - 0.3), Vector3(side * far, DecksPlan.CURB, DecksPlan.CROSS.x + 2.6), &"wet", WALK, Vector2.RIGHT, ["y-"])
		m.box(Vector3(side * DecksPlan.OLD_CURB - 0.02, 0, DecksPlan.CROSS.y + 3.0), Vector3(side * DecksPlan.OLD_CURB + 0.02, DecksPlan.CURB + 0.004, south), &"paint", Color(0.5, 0.4, 0.12, 0.6))
	# lane line and crossings
	var z := DecksPlan.CROSS.y + 6.0
	while z < DecksPlan.OLD_SOUTH:
		m.box(Vector3(-0.07, 0, z), Vector3(0.07, 0.006, z + 2.4), &"paint", Color(0.62, 0.46, 0.14, 0.7), Vector2.ZERO, ["y-", "x-", "x+", "z-", "z+"])
		z += 6.0
	for at: float in [DecksPlan.CROSS.y + 3.6, 40.0]:
		for k in 9:
			var x := -4.4 + k * 1.1
			m.box(Vector3(x - 0.27, 0, at), Vector3(x + 0.27, 0.007, at + 3.0), &"paint", Color(0.58, 0.57, 0.53, 0.7), Vector2.ZERO, ["y-", "x-", "x+", "z-", "z+"])


## Shops with flats over them from `from` to `to`, facing `toward`; the lots are whole windows wide.
func _row(from: Vector3, to: Vector3, toward: Vector3) -> void:
	var length := from.distance_to(to)
	var way := from.direction_to(to)
	var along := 0.0
	while along < length - 0.5:
		var windows := 3 if kit.random.randf() < 0.35 else 2
		var wide := minf(windows * StreetKit.FLAT_WIDE, length - along)
		if length - along - wide < StreetKit.FLAT_WIDE * 2.0:
			wide = minf(length - along, StreetKit.FLAT_WIDE * 3.0)
		var foot := from + way * (along + wide / 2.0) + Vector3.UP * DecksPlan.CURB
		along += wide
		if toward.x > 0.5 and foot.z + wide / 2.0 > DecksPlan.ALLEY.x and foot.z - wide / 2.0 < DecksPlan.ALLEY.y:
			_beside_alley(foot, wide)
			continue
		kit.mesher.at = StreetKit.frame(foot, toward)
		if wide < 4.0 or kit.random.randf() < 0.13:
			kit.shutter(wide)
		else:
			kit.shop(wide)
		kit.flats(wide, FLOORS)


## The lot that the alley cuts: plain wall up to its mouth, on either side.
func _beside_alley(foot: Vector3, wide: float) -> void:
	for part: Vector2 in [Vector2(foot.z - wide / 2.0, minf(DecksPlan.ALLEY.x, foot.z + wide / 2.0)), Vector2(maxf(DecksPlan.ALLEY.y, foot.z - wide / 2.0), foot.z + wide / 2.0)]:
		if part.y - part.x < 0.05:
			continue
		kit.mesher.at = StreetKit.frame(Vector3(foot.x, foot.y, (part.x + part.y) / 2.0), Vector3(1, 0, 0))
		kit.shutter(part.y - part.x)
		kit.mesher.solid_box(Vector3((part.x - part.y) / 2.0, StreetKit.SHOP_HIGH, -1.0), Vector3((part.y - part.x) / 2.0, CEILING, 0.0), &"facade", Color(0.3, 0.25, 0.2, 0.0), Vector2(8.0 * (FacadeAtlas.index_of(&"brick_tan") + 1) + 4.0, 5.0))


## The way up: an alley with two flights of stairs through a hole in the deck.
func _alley() -> void:
	var m := kit.mesher
	m.at = Transform3D.IDENTITY
	var low := DecksPlan.ALLEY.x
	var high := DecksPlan.ALLEY.y
	var west := DecksPlan.ALLEY_END
	var mouth := -DecksPlan.OLD_WALL
	m.solid_box(Vector3(west, -0.5, low), Vector3(mouth, DecksPlan.CURB, high), &"wet", Color(0.085, 0.08, 0.075, 0.7), Vector2.RIGHT, ["x-", "x+", "z-", "z+", "y-"])
	var kind := Vector2(8.0 * (FacadeAtlas.index_of(&"brick_red") + 1) + 4.0, 31.0)
	for wall: Array in [[low, Vector3(0, 0, 1)], [high, Vector3(0, 0, -1)]]:
		m.at = StreetKit.frame(Vector3((west + mouth) / 2.0, 0, wall[0]), wall[1])
		var half := (mouth - west) / 2.0
		m.solid_box(Vector3(-half, 0, -0.4), Vector3(half, CEILING, 0), &"facade", Color(0.36, 0.24, 0.19, 0.4), kind, ["x-", "x+", "y-", "y+", "z-"])
	m.at = StreetKit.frame(Vector3(west, 0, (low + high) / 2.0), Vector3(1, 0, 0))
	m.solid_box(Vector3(-2.4, 0, -0.4), Vector3(2.4, CEILING, 0), &"facade", Color(0.3, 0.27, 0.24, 0.5), kind, ["x-", "x+", "y-", "y+", "z-"])
	m.at = Transform3D.IDENTITY
	# two flights of forty steps: west and up, a landing, back east and up, out beside the deck's sidewalk
	var steps := 40
	var rise := (DecksPlan.STEP - DecksPlan.CURB) / (steps * 2.0)
	var going := 0.28
	var wide := 1.9
	var start := DecksPlan.STAIR_HOLE.end.x
	var turn := start - steps * going
	var near := high - 0.15 - wide / 2.0
	var far := low + 0.15 + wide / 2.0
	kit.stairs(Vector3(start, DecksPlan.CURB, near), Vector3.LEFT, steps, rise, going, wide)
	var landing := DecksPlan.CURB + steps * rise
	m.solid_box(Vector3(west, landing - 0.12, low), Vector3(turn, landing, high), &"metal", StreetKit.STEEL)
	kit.stairs(Vector3(turn, landing, far), Vector3.RIGHT, steps, rise, going, wide)
	for x: float in [start - 0.4, -14.5]:
		m.box(Vector3(x - 0.05, 4.6, low + 0.02), Vector3(x + 0.05, 4.7, high - 0.02), &"light", Color(DecksPlan.CYAN, 0.45))
		kit.lamp(Vector3(x, 4.2, (low + high) / 2.0), DecksPlan.CYAN, 1.3, 7.0)
	kit.lamp(Vector3(turn - 1.0, landing + 2.6, (low + high) / 2.0), DecksPlan.AMBER, 1.6, 8.0)
	m.box(Vector3(west + 0.02, landing + 2.7, 3.6), Vector3(west + 0.1, landing + 2.8, 4.8), &"light", Color(DecksPlan.AMBER, 0.5))
	m.at = StreetKit.frame(Vector3(-DecksPlan.OLD_WALL, 0, (low + high) / 2.0), Vector3(1, 0, 0))
	kit.sign_board(Vector3(0, 4.7, 0.1), Vector2(3.8, 0.95), false, 1.1)
	_arrow_up(Vector3(0, 3.7, 0.1))
	# bins, crates and a pipe that steams
	m.at = Transform3D.IDENTITY
	for k in 5:
		m.solid_box(Vector3(-12.0 - k * 1.5, DecksPlan.CURB, low + 0.05), Vector3(-11.1 - k * 1.5, DecksPlan.CURB + kit.random.randf_range(0.5, 1.2), low + 0.75), &"cloth", Color(0.1, kit.random.randf_range(0.1, 0.2), 0.14, 0.4))


## Three chevrons that point up: this way to the deck.
func _arrow_up(middle: Vector3) -> void:
	for k in 3:
		var foot := middle + Vector3(0, k * 0.22 - 0.3, 0)
		for side: float in [-1.0, 1.0]:
			var a := foot + Vector3(side * 0.42, 0, 0)
			var b := foot + Vector3(0, 0.24, 0)
			kit.mesher.bar(PackedVector3Array([a, b]), 0.035, &"light", Color(DecksPlan.MINT, 0.45), 4)


## The yard at the end of the street: walls all around it, open to the sky through the Coil's hole.
func _yard() -> void:
	var half := 21.0
	var north := -121.0
	_row(Vector3(-half, 0, north), Vector3(half, 0, north), Vector3(0, 0, 1))
	for side: float in [-1.0, 1.0]:
		_row(Vector3(side * half, 0, north), Vector3(side * half, 0, DecksPlan.CROSS.x), Vector3(-side, 0, 0))


## The deck from below: its slab with beams, columns at the curbs, strips of light, pipes along both sides.
func _ceiling() -> void:
	var m := kit.mesher
	m.at = Transform3D.IDENTITY
	var beam_low := CEILING - DecksPlan.BEAM
	var opening := DecksPlan.OPENING
	var z := DecksPlan.OLD_NORTH + 2.0
	var count := 0
	while z < DecksPlan.OLD_SOUTH + 4.0:
		var is_open := z > opening.position.y - 1.0 and z < opening.end.y + 1.0
		for span: Vector2 in ([Vector2(-10, opening.position.x), Vector2(opening.end.x, 10)] if is_open else [Vector2(-10, 10)]):
			m.box(Vector3(span.x, beam_low, z - 0.45), Vector3(span.y, CEILING, z + 0.45), &"concrete", Color(0.17, 0.165, 0.16, 0.2), Vector2.ZERO, ["y+"])
		for side: float in [-1.0, 1.0]:
			if count % 2 == 0:
				_column(Vector3(side * 5.85, 0, z), 1.05)
			# a strip of light between the beams, over each curb
			var strip := Vector3(side * 6.6, beam_low + 0.1, z + 4.0)
			m.box(strip - Vector3(0.08, 0.06, 1.5), strip + Vector3(0.08, 0.06, 1.5), &"light", Color(DecksPlan.AMBER.lerp(Color.WHITE, 0.2), 0.62))
			kit.lamp(strip + Vector3(-side * 0.8, -0.9, 0), DecksPlan.AMBER, 2.1, 12.5)
		if not is_open and count % 2 == 1:
			m.box(Vector3(-0.09, beam_low - 0.16, z - 1.4), Vector3(0.09, beam_low - 0.04, z + 1.4), &"light", Color(DecksPlan.AMBER.lerp(Color.WHITE, 0.25), 0.6))
			kit.lamp(Vector3(0, beam_low - 1.0, z), DecksPlan.AMBER, 1.8, 11.0)
		z += 8.0
		count += 1
	for x in range(-56, 57, 8):
		if absi(x) > 9:
			m.box(Vector3(x - 0.45, beam_low, DecksPlan.CROSS.x), Vector3(x + 0.45, CEILING, DecksPlan.CROSS.y), &"concrete", Color(0.17, 0.165, 0.16, 0.2), Vector2.ZERO, ["y+"])
		if x % 16 == 0:
			var strip := Vector3(x + 4.0, beam_low, (DecksPlan.CROSS.x + DecksPlan.CROSS.y) / 2.0)
			m.box(strip - Vector3(1.5, 0.06, 0.08), strip + Vector3(1.5, 0.06, 0.08), &"light", Color(DecksPlan.AMBER.lerp(Color.WHITE, 0.2), 0.62))
			kit.lamp(strip + Vector3.DOWN, DecksPlan.AMBER, 2.2, 13.0)
	for x: float in [-8.7, -8.1, -7.6, 7.7, 8.4, 8.9]:
		var y := CEILING - kit.random.randf_range(0.9, 1.5)
		var pipe := kit.random.randf_range(0.09, 0.24)
		m.bar(PackedVector3Array([Vector3(x, y, DecksPlan.OLD_NORTH), Vector3(x, y, DecksPlan.OLD_SOUTH + 4.0)]), pipe, &"metal", Color(0.25, 0.17, 0.12, 0.45), 10)
	# the rim of the opening, seen from below
	for x: float in [opening.position.x, opening.end.x]:
		m.box(Vector3(x - 0.25, beam_low - 0.2, opening.position.y - 0.4), Vector3(x + 0.25, CEILING, opening.end.y + 0.4), &"concrete", Color(0.22, 0.22, 0.22, 0.2), Vector2.ZERO, ["y+"])


## A column that carries the deck, with a warning band.
func _column(foot: Vector3, wide: float) -> void:
	var m := kit.mesher
	if _is_at_alley(signf(foot.x), foot.z):
		return
	m.solid_box(foot - Vector3(wide, 0, wide) / 2.0, foot + Vector3(wide / 2.0, CEILING, wide / 2.0), &"concrete", Color(0.29, 0.275, 0.255, 0.2), Vector2.ZERO, ["y-", "y+"])
	var rim := wide / 2.0 + 0.02
	m.box(foot + Vector3(-rim, 1.05, -rim), foot + Vector3(rim, 1.5, rim), &"paint", Color(0.75, 0.4, 0.06, 0.6), Vector2.ZERO, ["y-", "y+"])
	for k in 3:
		m.box(foot + Vector3(-rim - 0.004, 1.05, -rim + 0.1 + k * 0.36), foot + Vector3(rim + 0.004, 1.5, -rim + 0.26 + k * 0.36), &"cloth", Color(0.03, 0.03, 0.03, 0.3), Vector2.ZERO, ["y-", "y+", "z-", "z+"])


## Stalls on both sidewalks, between the columns.
func _stalls() -> void:
	var z := DecksPlan.OLD_NORTH + 13.0
	while z < DecksPlan.OLD_SOUTH - 8.0:
		for side: float in [-1.0, 1.0]:
			var is_alley := side < 0.0 and absf(z - 4.2) < 5.0
			# the pipes along the curb come down to the ground there
			var is_pipe := DecksPlan.pipes().any(func(line: PackedVector3Array) -> bool: return line[0].y < 1.0 and line[0].x * side > 0.0 and absf(line[0].lerp(line[2], 0.5).z - z) < 7.5)
			if kit.random.randf() < 0.62 and not is_alley and not is_pipe:
				var foot := Vector3(side * 6.15, DecksPlan.CURB, z + kit.random.randf_range(-1.0, 1.0))
				var place := StreetKit.frame(foot, Vector3(side, 0, 0))
				kit.mesher.at = place
				kit.stall(kit.random.randf_range(2.6, 3.6))
				stalls.append(place)
		z += 8.0
	kit.mesher.at = Transform3D.IDENTITY


## Water and steam pipes along the curbs, carried by the deck's columns and by posts, and the two that bring the rain
## down from the deck. All of them are rails for skates.
func _pipes() -> void:
	var m := kit.mesher
	var thick := DecksPlan.PIPE_THICK
	var under := Vector3.DOWN * thick
	var paint := [Color(0.34, 0.13, 0.06, 0.45), Color(0.09, 0.22, 0.2, 0.45)]
	for line in DecksPlan.pipes() + DecksPlan.climbing_pipes():
		m.at = Transform3D.IDENTITY
		var is_climbing := line[-1].y > DecksPlan.DECK
		var side := signf(line[0].x)
		var middle := PackedVector3Array(Array(line).map(func(point: Vector3) -> Vector3: return point + under))
		m.bar(middle, thick, &"metal", paint[1 if is_climbing else 0], 10)
		for i in line.size() - 1:
			m.at = Transform3D(Basis.looking_at(middle[i + 1] - middle[i]), (middle[i] + middle[i + 1]) / 2.0)
			var half := middle[i].distance_to(middle[i + 1]) / 2.0
			m.solid(Vector3(-thick, -thick, -half), Vector3(thick, thick, half))
		m.at = Transform3D.IDENTITY
		# a lit collar at either end: here one gets on
		for i: int in [0, -1]:
			var on := middle[i].move_toward(middle[1 if i == 0 else -2], 0.3)
			m.bar(PackedVector3Array([on, on.move_toward(middle[1 if i == 0 else -2], 0.09)]), thick + 0.02, &"light", Color(DecksPlan.MINT, 0.3), 10)
		# posts at the ends, or the pipe's own way down into the ground
		_post(middle[0].move_toward(middle[1], 0.12), thick if is_climbing or line[0].y < 1.0 else 0.05)
		if is_climbing:
			for part: float in [0.1, 0.9]:
				var hold := middle[2].lerp(middle[3], part)
				m.bar(PackedVector3Array([hold, Vector3(side * DecksPlan.OPENING.end.x, minf(hold.y, DecksPlan.DECK - 0.1), hold.z)]), 0.035, &"metal", StreetKit.STEEL, 5)
			m.block(middle[-1] + Vector3(0, -0.5, 0), Vector3(0.34, 0.42, 0.34), &"metal", paint[1])
		else:
			_post(middle[-1].move_toward(middle[-2], 0.12), 0.05)
		var z := DecksPlan.OLD_NORTH + 2.0
		while z < DecksPlan.OLD_SOUTH:
			for i in middle.size() - 1:
				var part := inverse_lerp(middle[i].z, middle[i + 1].z, z)
				var hold := middle[i].lerp(middle[i + 1], part)
				if part > 0.0 and part < 1.0 and hold.y < CEILING - 0.3 and not _is_at_alley(side, z):
					m.box(Vector3(hold.x, hold.y - 0.05, z - 0.05), Vector3(side * 5.4, hold.y + 0.05, z + 0.05), &"metal", StreetKit.STEEL)
			z += 16.0


## A post, or a pipe of its own, from the ground up to there.
func _post(top: Vector3, radius: float) -> void:
	kit.mesher.bar(PackedVector3Array([Vector3(top.x, 0.0, top.z), top]), radius, &"metal", StreetKit.STEEL, 8)


## Whether the alley leaves the street there, so that no column stands in its mouth.
func _is_at_alley(side: float, z: float) -> bool:
	return side < 0.0 and z > DecksPlan.ALLEY.x - 1.5 and z < DecksPlan.ALLEY.y + 1.5


## Cables across the street, and lanterns on some of them.
func _cables() -> void:
	var m := kit.mesher
	m.at = Transform3D.IDENTITY
	for k in 44:
		var z := kit.random.randf_range(DecksPlan.OLD_NORTH + 3.0, DecksPlan.OLD_SOUTH - 3.0)
		var a := Vector3(-DecksPlan.OLD_WALL, kit.random.randf_range(6.5, 12.0), z)
		var b := Vector3(DecksPlan.OLD_WALL, kit.random.randf_range(6.5, 12.0), z + kit.random.randf_range(-6.0, 6.0))
		var sag := kit.random.randf_range(0.5, 1.8)
		m.cable(a, b, sag, 0.02, &"cloth", Color(0.03, 0.03, 0.03, 0.3))
		if k % 9 == 0:
			for i in range(1, 8):
				var part := i / 8.0
				var at := a.lerp(b, part) + Vector3.DOWN * (sag * 4.0 * part * (1.0 - part) + 0.36)
				m.block(at, Vector3(0.22, 0.3, 0.22), &"light", Color([DecksPlan.AMBER, DecksPlan.MAGENTA, DecksPlan.WARM][i % 3], 0.22))


## A street's end: a tunnel mouth that cars drive in and out of, dark inside. Built facing back along the street.
func _tunnel(frame: Transform3D, half: float) -> void:
	var m := kit.mesher
	m.at = frame
	var deep := DecksPlan.TUNNEL
	m.solid_box(Vector3(-half - 1.0, TUNNEL_HIGH, -deep), Vector3(half + 1.0, CEILING, 0), &"concrete", Color(0.2, 0.19, 0.18, 0.2))
	m.solid_box(Vector3(-half - 1.0, 0, -deep - 1.0), Vector3(half + 1.0, TUNNEL_HIGH, -deep), &"concrete", Color(0.02, 0.02, 0.02, 0.0))
	for side: float in [-1.0, 1.0]:
		m.solid_box(Vector3(side * half, 0, -deep), Vector3(side * (half + 1.0), TUNNEL_HIGH, 0), &"concrete", Color(0.12, 0.115, 0.11, 0.2))
	m.box(Vector3(-half, TUNNEL_HIGH - 0.02, 0.0), Vector3(half, TUNNEL_HIGH + 0.3, 0.12), &"light", Color(DecksPlan.AMBER, 0.3))
	m.box(Vector3(-0.08, TUNNEL_HIGH - 0.2, -5.0), Vector3(0.08, TUNNEL_HIGH - 0.1, -2.0), &"light", Color(DecksPlan.AMBER, 0.4))
	kit.lamp(Vector3(0, 4.3, -3.0), DecksPlan.AMBER, 1.6, 10.0)
	kit.sign_board(Vector3(0, TUNNEL_HIGH + 2.2, 0.2), Vector2(half * 0.95, half * 0.95 / 4.0), false, 0.9)
