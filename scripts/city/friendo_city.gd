class_name FriendoCity
extends PlayPlace
## The city, made when the scene starts: city-gen lays it out on a worker thread, then this draws it and lets cars
## and people loose in it. Owns: the size and seed, the order things are made in, and how long each step took.

## City-gen runs streets a few metres past the edge of the ground with most seeds (at this size); 31, 14 and 7 stay on it.
@export var city_seed := 31
@export var city_size := 400.0  ## metres along each side
@export var hill_height := 3.0  ## metres; city-gen needs some ground to plan roads on
@export var car_count := 36
@export var person_count := 70

const GROUND := Color(0.36, 0.42, 0.27)
const SHORE := Color(0.55, 0.5, 0.38)
const SEA_LEVEL := -1.5
const FLY_SPEED := 14.0
const SPAWN_M := 45.0  ## from the middle of the city

var city: CityData
var timings := {}  ## step -> milliseconds

var _planning := -1  ## the worker's task while it runs

@onready var _traffic: CityTraffic = $Traffic
@onready var _crowd: CityCrowd = $Crowd
@onready var _camera: FreeFlyCamera = $Camera
@onready var _loading: Label = $Loading/Label


func _ready() -> void:
	_camera.move_speed = FLY_SPEED
	_camera.enabled = true
	_planning = WorkerThreadPool.add_task(_plan)
	while not WorkerThreadPool.is_task_completed(_planning):
		await get_tree().process_frame
	_end_planning()
	if city == null:
		push_error("FriendoCity: city-gen made no city for seed %d" % city_seed)
		return
	_draw()
	_loading.hide()
	print("FriendoCity: %d buildings, %d cars, %d people; milliseconds: %s" % [city.buildings.size(), _traffic.cars.size(), _crowd.people.size(), timings])
	finished.emit()


func _exit_tree() -> void:
	_end_planning()


## Seed and size: another seed is another place.
func place_name() -> String:
	return "%d/%d" % [city_seed, city_size]  # 31/400


## Every building's outline.
func fingerprint() -> int:
	var all := PackedVector2Array()
	for building in city.buildings:
		all.append_array(building.polygon)
	return hash(all)


## The whole ground.
func bounds() -> AABB:
	var area := city.heightmap_bounds
	return AABB(Vector3(area.position.x, -20.0, area.position.y), Vector3(area.size.x, 200.0, area.size.y)).grow(20.0)


## The height of the terrain or road there.
func ground_at(spot: Vector2) -> float:
	return city.get_height_at(spot)


## Places on the sidewalks near the middle, in no order.
func start_spots() -> Array[Vector3]:
	var middle := city.city_bounds.get_center()
	var out: Array[Vector3] = []
	for strip: SidewalkStrip in city.sidewalks:
		if not strip.is_corner and strip.curb_line.size() > 1 and strip.outer_line.size() > 1:
			var spot := PathLine.new(strip.curb_line).at(4.0).lerp(PathLine.new(strip.outer_line).at(4.0), 0.4)
			if spot.distance_to(middle) < SPAWN_M:
				out.append(Vector3(spot.x, ground_at(spot), spot.y))
	out.shuffle()
	out.append(Vector3(middle.x, ground_at(middle), middle.y))
	return out


## The cans stand by the buildings of this seed.
func put_out(cans: TrashCans) -> void:
	cans.build(city, city_seed)


func _end_planning() -> void:
	if _planning >= 0:
		WorkerThreadPool.wait_for_task_completion(_planning)
		_planning = -1


## On a worker thread: only data, nothing in the scene.
func _plan() -> void:
	var params := CityParams.new()
	params.city_size = Vector2.ONE * city_size
	params.enable_terrain = true
	params.terrain_max_height = hill_height
	params.road_bridges_enabled = false
	# as built up as city-gen makes a city of this size
	params.frontage_density = 1.0
	params.frontage_open_lot_share = 0.04
	params.frontage_setback_m = 1.0
	params.interior_density = 1.0
	params.interior_lot_spacing_m = 14.0
	params.core_radius_frac = 1.0
	var started := Time.get_ticks_msec()
	city = CityPipelineOrchestrator.generate(params, city_seed)
	timings["plan"] = Time.get_ticks_msec() - started


func _draw() -> void:
	_timed("ground", func() -> void:
		TerrainRenderer.render(city, self, true)
		var ground := StandardMaterial3D.new()
		ground.albedo_color = GROUND
		ground.roughness = 1.0
		(get_node("TerrainMesh") as MeshInstance3D).material_override = ground
		_add_shore())
	_timed("roads", func() -> void:
		RoadSurfaceRenderer.render(city, self)
		RoadMarkingsRenderer.render(city, self))
	_timed("buildings", func() -> void: ($Buildings as CityBuildings).build(city))
	_timed("dressing", func() -> void: ($Dressing as StreetDressing).build(city, city_seed))
	var claims := StreetClaims.new(city)
	_timed("cars", func() -> void: _traffic.start(city, claims, car_count, city_seed))
	_timed("people", func() -> void: _crowd.start(city, claims, person_count, city_seed))


## The city stands on an island: its ground ends in a bank down to the `Sea`.
func _add_shore() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var area := city.heightmap_bounds
	var corners: Array[Vector2] = [area.position, area.position + Vector2(area.size.x, 0.0), area.end, area.position + Vector2(0.0, area.size.y), area.position]
	for side in 4:
		var outward := corners[side].direction_to(corners[side + 1]).orthogonal()
		var steps := int(corners[side].distance_to(corners[side + 1]) / 4.0)
		for step in steps + 1:
			var at := corners[side].lerp(corners[side + 1], float(step) / steps)
			tool.set_normal(Vector3(outward.x, 0.6, outward.y).normalized())
			tool.add_vertex(Vector3(at.x, city.get_height_at(at), at.y))
			at += outward * 6.0
			tool.add_vertex(Vector3(at.x, SEA_LEVEL - 1.0, at.y))
	var bank := MeshInstance3D.new()
	bank.name = "Shore"
	bank.mesh = tool.commit()
	var sand := StandardMaterial3D.new()
	sand.albedo_color = SHORE
	sand.roughness = 1.0
	sand.cull_mode = BaseMaterial3D.CULL_DISABLED
	bank.material_override = sand
	add_child(bank)
	($Sea as Node3D).position = Vector3(area.get_center().x, SEA_LEVEL, area.get_center().y)


func _timed(step: String, work: Callable) -> void:
	var started := Time.get_ticks_msec()
	work.call()
	timings[step] = Time.get_ticks_msec() - started
