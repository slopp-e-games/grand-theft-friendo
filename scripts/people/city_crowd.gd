class_name CityCrowd
extends Node3D
## People who wander the sidewalks and cross at the crosswalks when no car is turning over them. Owns: where each
## person is and which way they go. What they look like is a body, how they move is `PersonMoves`.

const TURN_RATE := 6.0
const SIDE_ROOM := 0.9  ## metres either side of a sidewalk's middle that people use
const PEOPLE_DIR := "res://assets/models/people/"
const SURFACE_EASE := 1.2  ## metres a second a person steps up or down a curb

class Person:
	var body: Node3D
	var player: AnimationPlayer
	var moves: PersonMoves
	var stretch: SidewalkMap.Stretch
	var along := 0.0
	var forward := true  ## from the stretch's start to its end
	var speed := 1.1
	var side := 0.0
	var waiting := false
	var height := 0.0
	var facing := 0.0
	var next: SidewalkMap.Stretch

## Scenes to use as people beside the box figures: each needs a Skeleton3D with the standard bone names, facing +Z.
## Left empty, every model in PEOPLE_DIR is one.
@export var bodies: Array[PackedScene] = []
## How many of the people have one of `bodies`, 0 to 1; the rest are box figures.
@export_range(0.0, 1.0) var body_share := 0.17

var people: Array[Person] = []

var _city: CityData
var _claims: StreetClaims
var _map: SidewalkMap
var _random := RandomNumberGenerator.new()
var _moves := {}  ## body scene (null: the box figure) -> PersonMoves


func start(city: CityData, claims: StreetClaims, count: int, seed_value: int) -> void:
	_city = city
	_claims = claims
	_random.seed = seed_value
	_map = SidewalkMap.new(city)
	var walks := _map.stretches.filter(func(stretch: SidewalkMap.Stretch) -> bool: return stretch.crossing < 0 and stretch.line.length > 6.0)
	if walks.is_empty():
		return
	if bodies.is_empty():
		bodies = _built_people()
	var with_body := 0 if bodies.is_empty() else roundi(count * body_share)
	for i in count:
		_add(walks[_random.randi() % walks.size()], bodies[i % bodies.size()] if i < with_body else null)
	_claims.people.resize(people.size())


func _physics_process(delta: float) -> void:
	for i in people.size():
		var body := people[i].body
		_walk(people[i], delta)
		_claims.people[i] = Vector2.INF if people[i].waiting else Vector2(body.position.x, body.position.z)


## The finished characters in the game's files; none until they are built (config/characters/).
static func _built_people() -> Array[PackedScene]:
	var out: Array[PackedScene] = []
	for file in ResourceLoader.list_directory(PEOPLE_DIR):
		if file.ends_with(".glb"):
			out.append(load(PEOPLE_DIR + file))
	return out


## `scene`: what they look like; null for a box figure.
func _add(stretch: SidewalkMap.Stretch, scene: PackedScene) -> void:
	var person := Person.new()
	person.body = BoxPerson.new() if scene == null else scene.instantiate()
	add_child(person.body)
	var found := person.body.find_children("*", "Skeleton3D", true, false)
	if found.is_empty() or not BipedMoves.fits(found[0]):
		push_warning("CityCrowd: %s has no two-legged skeleton with the standard bone names" % scene.resource_path)
		person.body.queue_free()
		return
	var skeleton: Skeleton3D = found[0]
	if person.body is BoxPerson:
		(person.body as BoxPerson).dress(_random)
	if not _moves.has(scene):
		_moves[scene] = PersonMoves.new(skeleton)
	person.moves = _moves[scene]
	person.player = person.moves.player_for(skeleton)
	var size := _random.randf_range(0.92, 1.06)
	person.body.scale *= size
	person.speed = person.moves.walk_speed * size * _random.randf_range(0.9, 1.25)
	person.side = _random.randf_range(-SIDE_ROOM, SIDE_ROOM)
	person.stretch = stretch
	person.along = _random.randf() * stretch.line.length
	person.forward = _random.randf() < 0.5
	person.height = stretch.raise
	person.next = _pick_next(person)
	_stand(person, 1000.0)
	person.player.play(PersonMoves.WALK, -1.0, person.speed / (person.moves.walk_speed * size))
	person.player.seek(_random.randf() * 1.0, true)
	people.append(person)


func _walk(person: Person, delta: float) -> void:
	if person.waiting:
		if not _claims.can_cross(person.next.node, person.next.crossing):
			return
		person.waiting = false
		person.player.play(PersonMoves.WALK, -1.0, person.player.speed_scale)
		_enter_next(person)
	person.along += person.speed * delta * (1.0 if person.forward else -1.0)
	if person.along < 0.0 or person.along > person.stretch.line.length:
		person.along = clampf(person.along, 0.0, person.stretch.line.length)
		if person.next.crossing >= 0 and person.next != person.stretch and not _claims.can_cross(person.next.node, person.next.crossing):
			person.waiting = true
			person.player.play(PersonMoves.IDLE)
		else:
			_enter_next(person)
	_stand(person, delta)


func _enter_next(person: Person) -> void:
	var place := person.stretch.to if person.forward else person.stretch.from
	if person.stretch.crossing >= 0:
		_claims.end_crossing(person.stretch.node, person.stretch.crossing)
	person.stretch = person.next
	person.forward = person.stretch.from == place
	person.along = 0.0 if person.forward else person.stretch.line.length
	if person.stretch.crossing >= 0:
		_claims.start_crossing(person.stretch.node, person.stretch.crossing)
	person.next = _pick_next(person)


## Any stretch at the place ahead but the one they are on; back the way they came where it is a dead end.
func _pick_next(person: Person) -> SidewalkMap.Stretch:
	var place := person.stretch.to if person.forward else person.stretch.from
	var ways: Array = _map.from_place[place].filter(func(way: SidewalkMap.Stretch) -> bool: return way != person.stretch)
	return person.stretch if ways.is_empty() else ways[_random.randi() % ways.size()]


func _stand(person: Person, delta: float) -> void:
	var line := person.stretch.line
	var way := line.direction(person.along)
	var side := person.side if person.stretch.crossing < 0 else person.side * 0.7
	var spot := line.at(person.along) + way.orthogonal() * side
	person.height = move_toward(person.height, person.stretch.raise, SURFACE_EASE * delta)
	var goal := Vector3(spot.x, _city.get_height_at(spot) + person.height, spot.y)
	var body := person.body
	# a new stretch starts a step to the side: walk over, do not jump
	var shift := goal - body.position
	body.position = goal if delta > 1.0 or shift.length() > 6.0 else body.position + shift.limit_length(person.speed * 1.4 * delta)
	var heading := Vector2(shift.x, shift.z) if delta < 1.0 and shift.length() > 0.02 else way * (1.0 if person.forward else -1.0)
	person.facing = lerp_angle(person.facing, atan2(heading.x, heading.y), 1.0 if delta > 1.0 else minf(1.0, TURN_RATE * delta))
	body.rotation.y = person.facing
