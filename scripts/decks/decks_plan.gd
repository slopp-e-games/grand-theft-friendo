class_name DecksPlan
extends RefCounted
## The sizes of the Decks' test block, in metres: three levels, the streets on them, and where the ways between them
## are. All of them are proposals until the block has been driven. North is -Z.

const STEP := 14.0  ## from level to level: two turns of the spiral, four floors
const OLD := 0.0  ## the old streets
const DECK := OLD + STEP  ## the city street
const FAST := DECK + STEP  ## the fast road
const DECK_THICK := 1.0
const BEAM := 0.8  ## under the deck's slab

# The old street, covered: along Z at X 0, and a cross street at its north end.
const OLD_NORTH := -66.0
const OLD_SOUTH := 98.0
const OLD_WALL := 9.5  ## from the middle of the street to the shops
const OLD_CURB := 5.0
const CURB := 0.15
const CROSS := Vector2(-80.0, -66.0)  ## the cross street's edges along Z, the same on the deck
const CROSS_END := 62.0  ## where it goes into its tunnels, either way
const TUNNEL := 16.0

# The hole in the deck that lets the sky into the old street.
const OPENING := Rect2(-6.5, -15.0, 13.0, 50.0)

# The deck's street: a road either side of the opening.
const DECK_SOUTH := 112.0
const PROMENADE := 9.0  ## from the middle to the road
const DECK_ROAD := 16.0  ## to the sidewalk
const DECK_WALL := 21.0  ## to the towers
const DECK_WEST := -60.0  ## where the cross street goes under a gate house, west
const DECK_EAST := 40.0  ## and east

# The Coil: one spiral past all three levels.
const COIL := Vector2(0.0, -100.0)  ## X and Z of its middle
const COIL_RADIUS := 13.0
const COIL_WIDTH := 7.0
const COIL_HOLE := Rect2(-17.6, -117.6, 35.2, 35.6)
const COIL_TURNS := 4.0833  ## four, and a little more to drive off
const COIL_FLAT := 5.0  ## metres of level road either side of each level's way in

# The alley with the stairs, west of the old street.
const ALLEY := Vector2(2.0, 6.4)  ## its walls along Z
const ALLEY_END := -34.0
const STAIR_HOLE := Rect2(-33.4, 2.0, 13.0, 4.4)

# The pipes along the old street's curbs, and the two that go on up to the opening's edge: also the way back up on
# skates. Metres; lengths are along the street, from the middle of the opening.
const PIPE_X := 4.4  ## far enough from the columns that nobody on skates is caught by them
const PIPE_THICK := 0.11  ## its radius
const PIPE_LOW := 0.75  ## the top of it where one can jump on
const PIPE_HIGH := 3.4
const PIPE_RISE := 0.5  ## metres up a metre along
const PIPE_GAP := 5.0
const PIPE_LONG := 20.0
const PIPE_NEAR := 23.0  ## where the pipe nearest to the opening's middle ends
const PIPE_TOP := 15.3  ## just over the rail around the opening
const PIPE_TOP_X := 5.95

# The fast road.
const FAST_WIDTH := 23.0
const FAST_Z := -72.0
const FAST_BEND := 110.0  ## metres of radius
const FAST_REACH := 260.0
const FAST_STAIR := Vector2(-27.0, -57.4)  ## X and Z of the stair tower from the deck

const AMBER := Color(1.0, 0.6, 0.27)
const WARM := Color(1.0, 0.78, 0.55)
const CYAN := Color(0.25, 0.8, 1.0)
const MAGENTA := Color(1.0, 0.16, 0.46)
const MINT := Color(0.32, 1.0, 0.66)


## The tops of the pipes along the curbs: from both ends of the street toward the opening, two on each side, the first
## of them low enough at its start to jump on.
static func pipes() -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	var rise := (PIPE_HIGH - PIPE_LOW) / PIPE_RISE
	var far := -PIPE_NEAR - PIPE_GAP - PIPE_LONG * 2.0
	for side: float in [-1.0, 1.0]:
		for way: float in [-1.0, 1.0]:
			out.append(_pipe(side, way, [Vector3(PIPE_X, PIPE_LOW, far), Vector3(PIPE_X, PIPE_LOW, far + 3.5),
					Vector3(PIPE_X, PIPE_HIGH, far + 3.5 + rise), Vector3(PIPE_X, PIPE_HIGH, far + PIPE_LONG)]))
			out.append(_pipe(side, way, [Vector3(PIPE_X, PIPE_HIGH, -PIPE_NEAR - PIPE_LONG), Vector3(PIPE_X, PIPE_HIGH, -PIPE_NEAR)]))
	return out


## The tops of the two that climb from there to the edge of the opening: southward in the east, northward in the west.
static func climbing_pipes() -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	var start := -PIPE_NEAR + PIPE_GAP
	var clear := DECK - 0.7  # over the columns' tops it bends out to the edge
	for side: float in [-1.0, 1.0]:
		out.append(_pipe(side, side, [Vector3(PIPE_X, PIPE_HIGH, start), Vector3(PIPE_X, PIPE_HIGH, start + 2.0),
				Vector3(PIPE_X, clear, start + 2.0 + (clear - PIPE_HIGH) / PIPE_RISE), Vector3(PIPE_TOP_X, PIPE_TOP, start + 2.0 + (PIPE_TOP - PIPE_HIGH) / PIPE_RISE)]))
	return out


## A pipe on one side of the street, its points given as metres from the middle of the street, up, and along `way`.
static func _pipe(side: float, way: float, points: Array[Vector3]) -> PackedVector3Array:
	return PackedVector3Array(points.map(func(point: Vector3) -> Vector3: return Vector3(side * point.x, point.y, OPENING.get_center().y + way * point.z)))


## The middle of the fast road, from the west to the south, a point every few metres.
static func fast_line() -> PackedVector3Array:
	var line := PackedVector3Array()
	for i in 14:
		line.append(Vector3(-FAST_REACH + FAST_REACH * i / 14.0, FAST, FAST_Z))
	for i in 33:
		var angle := PI / 2.0 * i / 32.0
		line.append(Vector3(sin(angle) * FAST_BEND, FAST, FAST_Z + FAST_BEND - cos(angle) * FAST_BEND))
	for i in range(1, 13):
		line.append(Vector3(FAST_BEND, FAST, FAST_Z + FAST_BEND + FAST_REACH * i / 13.0))
	return line


## The middle of the Coil's ramp, from the old street to the fast road: level where it meets a level, eased between.
static func coil_line() -> PackedVector3Array:
	var line := PackedVector3Array()
	var steps := 245
	for i in steps + 1:
		var turns := COIL_TURNS * i / steps
		var angle := turns * TAU
		line.append(Vector3(COIL.x + sin(angle) * COIL_RADIUS, coil_height(turns), COIL.y + cos(angle) * COIL_RADIUS))
	return line


## How high the Coil is after so many turns, 0 to 4.
static func coil_height(turns: float) -> float:
	var level := clampf(floorf(turns / 2.0), 0.0, 1.0)
	var flat := COIL_FLAT / (TAU * COIL_RADIUS)
	var part := clampf((turns - level * 2.0 - flat) / (2.0 - 2.0 * flat), 0.0, 1.0)
	# a short ease at both ends, so that no wheel meets an edge
	var ease := 0.08
	var eased := part
	if part < ease:
		eased = part * part / (2.0 * ease)
	elif part > 1.0 - ease:
		eased = 1.0 - ease - (1.0 - part) * (1.0 - part) / (2.0 * ease)
	else:
		eased = part - ease / 2.0
	return maxf(OLD + STEP * (level + eased / (1.0 - ease)), OLD + 0.02)


## How far a place is from the middle of the fast road, seen from above.
static func from_fast(place: Vector2) -> float:
	var line := fast_line()
	var least := INF
	for i in line.size() - 1:
		var near := Geometry2D.get_closest_point_to_segment(place, Vector2(line[i].x, line[i].z), Vector2(line[i + 1].x, line[i + 1].z))
		least = minf(least, near.distance_to(place))
	return least
