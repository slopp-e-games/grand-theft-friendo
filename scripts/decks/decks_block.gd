class_name DecksBlock
extends PlayPlace
## One block of the Decks, all three levels of it: a covered old street, a city street on the deck above, the fast
## road over both, and two ways up from each to the next. Made when the scene starts, the same from the same seed.
## Owns: the order things are made in, the lamps, and how many people walk where.

@export var block_seed := 5
@export var person_count := 200  ## about; people at stalls come on top
@export var lamp_reach := 62.0  ## metres from the camera at which lamps begin to fade out

const SKYLINE_REACH := 620.0
const LAMP_POWER := 2.1
const EDGE := 0.35  ## from a wall to where people walk

var timings := {}  ## step -> milliseconds
var traffic := DecksTraffic.new()

var _fingerprint := 0
var _materials := DecksMaterials.new()
var _walkers := StreetWalkers.new()

@onready var _loading: Label = $Loading/Label
@onready var _camera: FreeFlyCamera = $Camera


## Builds the block, then lets the player in.
func _ready() -> void:
	_camera.enabled = true
	await get_tree().process_frame  # the loading line is drawn first
	var lamps: Array[Dictionary] = []
	var street := OldStreet.new(StreetKit.new(BlockMesher.new(), block_seed))
	_timed("old street", street.build)
	_timed("old street's meshes", func() -> void: street.kit.mesher.build(self, _materials.of, [&"light", &"sign", &"paint"]))
	var deck := StreetKit.new(BlockMesher.new(), block_seed + 1)
	_timed("deck", func() -> void:
		DeckStreet.new(deck).build()
		FastRoad.new(deck).build()
		# Last, so that nothing before it comes out otherwise.
		DeckStores.new(deck).build()
		Bodegas.new(deck).build())
	_timed("deck's meshes", func() -> void: deck.mesher.build(self, _materials.of, [&"light", &"sign", &"paint"]))
	var around := StreetKit.new(BlockMesher.new(), block_seed + 2)
	around.mesher.tile_m = 260.0
	_timed("skyline", func() -> void:
		Towers.new(around).skyline(Rect2(-62, -165, 125, 295), SKYLINE_REACH)
		around.mesher.slab(Rect2(-900, -900, 1800, 1800), [DeckStreet.PLATE], DecksPlan.DECK - 0.01, 0.5, &"wet", DeckStreet.ROAD, &"concrete", StreetKit.CONCRETE)
		around.mesher.build(self, _materials.of, [&"light", &"sign", &"facade", &"concrete", &"metal", &"wet"]))
	_fingerprint = hash([street.kit.mesher.fingerprint(), deck.mesher.fingerprint()])
	lamps.append_array(street.kit.lamps)
	lamps.append_array(deck.lamps)
	_timed("lamps", _hang.bind(lamps))
	add_child(traffic)
	_timed("cars", traffic.build.bind(_materials, block_seed))
	add_child(_walkers)
	_timed("people", _let_people_in.bind(street))
	_timed("mirrors", _add_mirrors)
	DeckStores.furnish(self)
	Bodegas.furnish(self)
	_fence()
	_loading.hide()
	print("DecksBlock: %d lamps, %d people; milliseconds: %s" % [lamps.size(), _walkers.walking, timings])  # DecksBlock: 214 lamps, 190 people; milliseconds: { "old street": 210 }
	finished.emit()


## Another seed is another place.
func place_name() -> String:
	return "decks/%d" % block_seed  # decks/5


## Every triangle of the three levels.
func fingerprint() -> int:
	return _fingerprint


## Where the jam's cars are, lane by lane, for a test of two computers.
func jam() -> Array[Vector3]:
	return traffic.jam()


## From under the old street to over the fast road.
func bounds() -> AABB:
	return AABB(Vector3(-DecksPlan.FAST_REACH, -5.0, -DecksPlan.FAST_REACH), Vector3(DecksPlan.FAST_REACH * 2.0, 200.0, DecksPlan.FAST_REACH * 2.0 + 60.0))


## The sidewalks of the old street, away from the stalls, near the middle first.
func start_spots() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for z: float in [46.0, 38.0, 54.0, 30.0, 22.0, 62.0]:
		for side: float in [-1.0, 1.0]:
			out.append(Vector3(side * 8.2, DecksPlan.CURB, z))
	return out


## Cans along the old street and on the deck's sidewalks.
func put_out(cans: TrashCans) -> void:
	var spots: Array[Vector3] = []
	for k in 9:
		for side: float in [-1.0, 1.0]:
			spots.append(Vector3(side * 5.5, DecksPlan.CURB, DecksPlan.OLD_NORTH + 9.0 + k * 16.0))
			spots.append(Vector3(side * (DecksPlan.DECK_ROAD + 1.2), DecksPlan.DECK + DecksPlan.CURB, -44.0 + k * 16.0))
	cans.build_at(spots, block_seed)


## Cars and people go where they are at that time.
func set_clock(seconds: float) -> void:
	traffic.set_clock(seconds)
	_walkers.set_clock(seconds)


## The lamps as lights without shadows; far ones fade out.
func _hang(lamps: Array[Dictionary]) -> void:
	var holder := Node3D.new()
	holder.name = "Lamps"
	add_child(holder)
	for lamp in lamps:
		var light := OmniLight3D.new()
		light.position = lamp["at"]
		light.light_color = lamp["colour"]
		light.light_energy = lamp["energy"] * LAMP_POWER
		light.omni_range = lamp["reach"]
		light.omni_attenuation = 1.1
		light.light_specular = 0.6
		light.light_volumetric_fog_energy = 1.1
		light.distance_fade_enabled = true
		light.distance_fade_begin = lamp_reach
		light.distance_fade_length = 20.0
		holder.add_child(light)


## Who walks and stands where.
func _let_people_in(street: OldStreet) -> void:
	_walkers.prepare(_materials.noise(), block_seed)
	var low := DecksPlan.CURB
	var high := DecksPlan.DECK + DecksPlan.CURB
	var south := DecksPlan.OLD_SOUTH + 8.0
	var part := person_count / 100.0
	var random := RandomNumberGenerator.new()
	random.seed = block_seed
	for side: float in [-1.0, 1.0]:
		var wall := side * (DecksPlan.OLD_WALL - EDGE)
		_walkers.add_stretch(Vector3(wall - side * 0.6, low, south), Vector3(wall - side * 0.6, low, DecksPlan.CROSS.y + 1.5), int(44 * part), 0.75)
		_walkers.add_stretch(Vector3(side * 3.55, 0.0, south), Vector3(side * 3.55, 0.0, DecksPlan.CROSS.y + 1.5), int(9 * part), 0.2)
		_walkers.add_stretch(Vector3(side * (DecksPlan.CROSS_END + 8.0), low, DecksPlan.CROSS.y - 1.3), Vector3(side * 9.0, low, DecksPlan.CROSS.y - 1.3), int(5 * part), 0.6)
		_walkers.add_stretch(Vector3(side * (DecksPlan.DECK_WALL - 2.4), high, DecksPlan.DECK_SOUTH + 8.0), Vector3(side * (DecksPlan.DECK_WALL - 2.4), high, -50.0), int(20 * part), 1.4)
		_walkers.add_stretch(Vector3(side * 7.9, high, DecksPlan.DECK_SOUTH + 8.0), Vector3(side * 7.9, high, -58.0), int(5 * part), 0.6)
	for place in street.stalls:
		for k in random.randi_range(0, 3):
			_walkers.add_standing(place * Vector3(-0.9 + k * 0.85, 0.0, 1.35), place.basis * Vector3(random.randf_range(-0.3, 0.3), 0, -1))
		_walkers.add_standing(place * Vector3(0.2, 0.0, -1.05), place.basis.z)
	for k in 7:
		_walkers.add_standing(Vector3(-5.6 + k * 0.4, high, DecksPlan.OPENING.end.y + 0.55 + (k % 2) * 0.5) if k % 3 else Vector3(7.1, high, -8.0 + k * 5.0), Vector3(0, 0, -1) if k % 3 else Vector3(-1, 0, 0))
	for clerk: Transform3D in DeckStores.clerks() + Bodegas.clerks():
		_walkers.add_standing(clerk.origin, clerk.basis.z)
	_walkers.finish()


## What wet ground and glass mirror where the screen doesn't show it, taken once.
func _add_mirrors() -> void:
	for z: float in [-73.0, -40.0, -5.0, 30.0, 65.0]:
		var probe := ReflectionProbe.new()
		probe.size = Vector3(19.4, 13.2, 36.0) if z > -60.0 else Vector3(44.0, 13.2, 30.0)
		probe.position = Vector3(0, 6.5, z)
		probe.origin_offset = Vector3(0, -4.0, 0)
		probe.box_projection = true
		probe.interior = true
		probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		probe.max_distance = 60.0
		probe.enable_shadows = false
		probe.update_mode = ReflectionProbe.UPDATE_ONCE
		add_child(probe)


## Invisible walls across the fast road's far ends, where it stops.
func _fence() -> void:
	var body := StaticBody3D.new()
	body.name = "Fence"
	var line := DecksPlan.fast_line()
	for end: Array in [[line[1], Vector3(1, 40, 40)], [line[-2], Vector3(40, 40, 1)]]:
		var shape := BoxShape3D.new()
		shape.size = end[1]
		var holder := CollisionShape3D.new()
		holder.shape = shape
		holder.position = end[0]
		body.add_child(holder)
	add_child(body)


## Runs a step and writes down how long it took.
func _timed(step: String, work: Callable) -> void:
	var started := Time.get_ticks_msec()
	work.call()
	timings[step] = Time.get_ticks_msec() - started
