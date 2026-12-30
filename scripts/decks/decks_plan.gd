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
