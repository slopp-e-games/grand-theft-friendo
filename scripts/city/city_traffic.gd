class_name CityTraffic
extends Node3D
## Cars that drive the city's lanes: each keeps its distance, waits at a junction until its turn is free, and picks
## where to go next at random. Owns: every car's place and speed. The lanes and turns are city-gen's
## (`CityData.lanes`, `JunctionData.movements`); a turn is claimed through `StreetClaims`.
##
## A car is one distance along one line: its front axle on a lane, or on the turn between two lanes. The rear axle
## is drawn behind it, so the body cuts corners like a real one.

const GAP := 1.8  ## metres kept between bumpers at a stand
const HEADWAY := 0.9  ## seconds of driving kept free ahead
const BRAKING := 4.0
const PULLING := 2.2
const TURN_SPEED := 5.0
const TIGHT_TURN_SPEED := 3.0
const STOP_SHORT := 0.4  ## metres before the end of the lane
const ROAD_TOP := RoadSurfaceRenderer.ROAD_Y_OFFSET
const MIN_START_LANE := 22.0  ## metres a lane needs before a car starts on it
const STOP_ROOM := 5.0  ## metres beyond its own length a car needs to stop on a lane with its tail straight
const TURNS_AT_ONCE := 5  ## the most short lanes in a row a car claims its way across
const BODY_WIDTH := 2.0  ## closer than this to the line a car follows, another car is in its way
const PERSON_ROOM := 1.5  ## and a person closer than this
const LOOK_EVERY := 3  ## physics steps between a car's looks around
const LOOK_STEP := 1.2  ## metres between the spots it looks at
const PATIENCE := 5.0  ## seconds before a car stops giving way to one that gives way to it in turn
const AXLE_SHARE := 0.6  ## of a car's length, between its axles

class Car:
	var node: Node3D
	var rig: PartTraitRig
	var length := 4.5
	var lane: LaneData
	var turn: MovementData  ## the turn it is on, or the one it takes next
	var turning := false
	var granted := false
	var then: Array[MovementData] = []  ## turns already claimed beyond `turn`, across lanes too short to stop on
	var along := 0.0
	var speed := 0.0
	var eager := 1.0  ## how much of the limit it drives
	var leaving: MovementData  ## the turn its tail is still in
	var past := 0.0  ## metres since it left that turn, or since it left the lane
	var rear := Vector2.ZERO
	var front := Vector2.ZERO  ## the middle of its front bumper, and `back` of its rear one, half a width in
	var back := Vector2.ZERO
	var heading := Vector2.DOWN
	var waited := 0.0
	var clear := INF  ## metres from its nose to whatever it last saw in its way
	var blocker: Car

	func nose() -> float:
		return along + length * (1.0 - AXLE_SHARE) / 2.0

	func tail() -> float:
		return nose() - length

var cars: Array[Car] = []

var _city: CityData
var _claims: StreetClaims
var _random := RandomNumberGenerator.new()
var _lines := {}  ## LaneData or MovementData -> PathLine
var _on := {}  ## LaneData or MovementData -> its cars, the one in front first
var _step := 0
var _left := {}  ## LaneData -> the car that left it last, while its tail is still there


func start(city: CityData, claims: StreetClaims, count: int, seed_value: int) -> void:
	_city = city
	_claims = claims
	_random.seed = seed_value
	var scenes := TrafficCars.load_scenes()
	if scenes.is_empty():
		return
	var lanes := city.lanes.filter(func(lane: LaneData) -> bool:
		return lane.length >= MIN_START_LANE and not city.movements_from_lane(lane.id).is_empty())
	if lanes.is_empty():
		return
	# This city has one kind of street, so it gets the traffic of both of the new one's lower levels.
	var often := TrafficCars.DECK_STREETS.merged(TrafficCars.OLD_STREETS)
	for i in count:
		var preset := TrafficCars.pick(scenes, often, _random)
		var car := Car.new()
		var added := TrafficCars.add(scenes[preset], preset, self, _random)
		car.node = added["car"]
		car.rig = added["rig"]
		car.length = _length_of(car.node)
		car.eager = _random.randf_range(0.75, 1.0)
		if _place(car, lanes):
			cars.append(car)
		else:
			car.node.queue_free()


func _physics_process(delta: float) -> void:
	_step += 1
	for i in cars.size():
		var car := cars[i]
		if (_step + i) % LOOK_EVERY == 0:
			_look(car, i)
		_drive(car, delta)
		_show(car)


## Somewhere free on one of `lanes`.
func _place(car: Car, lanes: Array) -> bool:
	for attempt in 40:
		var lane: LaneData = lanes[_random.randi() % lanes.size()]
		if _on.has(lane):
			continue
		car.lane = lane
		car.along = _random.randf_range(car.length + 4.0, lane.length - 6.0)
		_pick_turn(car)
		if car.turn == null or car.along > car.turn.from_s - 4.0:
			continue
		_on[lane] = [car]
		var line := _line(lane)
		car.rear = line.at(car.along) - line.direction(car.along) * car.length * AXLE_SHARE
		_show(car)
		return true
	return false


func _drive(car: Car, delta: float) -> void:
	var line: Variant = car.turn if car.turning else car.lane
	var limit := car.lane.speed_mps * car.eager
	if car.turning:
		limit = TIGHT_TURN_SPEED if car.turn.tight else TURN_SPEED
	var free := minf(_room_ahead(car, line), car.clear)
	if not car.turning:
		var stop := car.turn.from_s - STOP_SHORT - car.nose()
		if not car.granted and stop < _stopping(car.speed) + 3.0 and _claim_way(car):
			car.granted = true
		if car.granted:
			var slow := TIGHT_TURN_SPEED if car.turn.tight else TURN_SPEED
			limit = minf(limit, sqrt(slow * slow + 2.0 * BRAKING * 0.6 * maxf(car.turn.from_s - car.along, 0.0)))
		else:
			free = minf(free, stop)
	var target := minf(limit, _speed_for(free, car.speed))
	car.speed = move_toward(car.speed, target, (PULLING if target > car.speed else BRAKING * 2.0) * delta)
	car.waited = car.waited + delta if car.speed < 0.2 else 0.0
	_advance(car, car.speed * delta)
	if car.waited > 6.0 and not car.turning and not car.granted:
		_pick_turn(car)  # try another way before the wait turns into a jam
		car.waited = 0.0


func _advance(car: Car, step: float) -> void:
	car.along += step
	car.clear -= step
	car.past += step
	if car.leaving != null and not car.turning and car.past > car.length:
		_claims.leave_turn(car.leaving)
		car.leaving = null
	if _left.get(car.lane) == car and car.turning and car.past > car.length:
		_left.erase(car.lane)
	if not car.turning and car.granted and car.along >= car.turn.from_s:
		(_on[car.lane] as Array).erase(car)
		_left[car.lane] = car
		car.along -= car.turn.from_s
		car.past = car.along
		if car.leaving != null:
			_claims.leave_turn(car.leaving)
			car.leaving = null
		car.turning = true
		(_on.get_or_add(car.turn, []) as Array).append(car)
	elif car.turning and car.along >= _line(car.turn).length:
		(_on[car.turn] as Array).erase(car)
		if _left.get(car.lane) == car:
			_left.erase(car.lane)
		car.along += car.turn.to_s - _line(car.turn).length
		car.leaving = car.turn
		car.past = car.along - car.turn.to_s
		car.lane = _city.lane_by_id(car.turn.to_lane)
		(_on.get_or_add(car.lane, []) as Array).append(car)
		car.turning = false
		car.granted = not car.then.is_empty()
		if car.granted:
			car.turn = car.then.pop_front()
		else:
			_pick_turn(car)


## Metres from this car's nose to the tail of whatever is in front of it on its way.
func _room_ahead(car: Car, line: Variant) -> float:
	var queue: Array = _on[line]
	var place := queue.find(car)
	if place > 0:
		return (queue[place - 1] as Car).tail() - car.nose() - GAP
	var room := INF
	if not car.turning:
		var gone: Car = _left.get(car.lane)
		if gone != null and gone != car:
			room = car.turn.from_s + gone.past - gone.length - car.along - GAP
		var turners: Array = _on.get(car.turn, [])
		if not turners.is_empty():
			room = minf(room, car.turn.from_s + (turners[-1] as Car).tail() - car.nose() - GAP)
	var onto: LaneData = _city.lane_by_id(car.turn.to_lane)
	var there: Array = _on.get(onto, [])
	if not there.is_empty():
		var to_lane := _line(car.turn).length - (car.along if car.turning else car.along - car.turn.from_s)
		room = minf(room, to_lane + (there[-1] as Car).tail() - car.turn.to_s - (car.nose() - car.along) - GAP)
	return room


## Looks along the way ahead for a car or a person standing in it: a tail that sticks out, someone at a corner.
## Of two cars in each other's way the first in the list goes; one stuck for long squeezes past.
func _look(car: Car, index: int) -> void:
	car.clear = INF
	car.blocker = null
	if car.waited > PATIENCE * 2.0:
		return
	var sight := _stopping(car.speed) + 5.0
	var here := _line(car.turn if car.turning else car.lane).at(car.along)
	var near_cars: Array[Car] = []
	for i in cars.size():
		var other := cars[i]
		if other == car or other.front.distance_to(here) > sight + 8.0:
			continue
		if other.blocker == car and (index < i or car.waited > PATIENCE):
			continue
		near_cars.append(other)
	var near_people: Array[Vector2] = []
	for person in _claims.people:
		if person.distance_to(here) < sight + 4.0:
			near_people.append(person)
	if near_cars.is_empty() and near_people.is_empty():
		return
	var overhang := car.nose() - car.along
	var ahead := overhang
	while ahead < overhang + sight:
		var spot := _spot_ahead(car, ahead)
		for other in near_cars:
			var closest := Geometry2D.get_closest_point_to_segment(spot, other.back, other.front)
			if closest.distance_to(spot) < BODY_WIDTH and (closest - here).dot(car.heading) > 0.0:
				car.blocker = other
		for person in near_people:
			if person.distance_to(spot) < PERSON_ROOM:
				car.clear = ahead - overhang - LOOK_STEP
				return
		if car.blocker != null:
			car.clear = ahead - overhang - LOOK_STEP
			return
		ahead += LOOK_STEP


## The place `ahead` metres past the front axle on the way this car takes.
func _spot_ahead(car: Car, ahead: float) -> Vector2:
	var at := car.along + ahead
	var turn := car.turn
	if not car.turning:
		if at <= turn.from_s:
			return _line(car.lane).at(at)
		at -= turn.from_s
	var arc := _line(turn)
	if at <= arc.length:
		return arc.at(at)
	return _line(_city.lane_by_id(turn.to_lane)).at(at - arc.length + turn.to_s)


## Claims the next turn when nothing crosses it and the whole car fits on the lane behind it. A lane too short to
## stop on is crossed in one go, so the turn after it is claimed as well.
func _claim_way(car: Car) -> bool:
	if (_on[car.lane] as Array)[0] != car:
		return false
	var way: Array[MovementData] = [car.turn]
	while true:
		var last: MovementData = way[-1]
		if not _claims.can_turn(last):
			return false
		var onto: LaneData = _city.lane_by_id(last.to_lane)
		var there: Array = _on.get(onto, [])
		var next := _turn_off(onto, last.to_s)
		if next != null and next.from_s - last.to_s < car.length + STOP_ROOM and way.size() < TURNS_AT_ONCE:
			if not there.is_empty():
				return false
			way.append(next)
			continue
		if not there.is_empty() and (there[-1] as Car).tail() - last.to_s < car.length + GAP:
			return false
		break
	for turn in way:
		_claims.take_turn(turn)
	car.then = way.slice(1)
	return true


func _pick_turn(car: Car) -> void:
	car.turn = _turn_off(car.lane, car.along)


## Any turn off `lane` after `along`; one too tight for a car only when there is no other.
func _turn_off(lane: LaneData, along: float) -> MovementData:
	var ways := _city.movements_from_lane(lane.id)
	var easy := ways.filter(func(way: MovementData) -> bool: return not way.tight and way.from_s > along)
	if easy.is_empty():
		easy = ways
	return null if easy.is_empty() else easy[_random.randi() % easy.size()]


func _show(car: Car) -> void:
	var line: PathLine = _line(car.turn if car.turning else car.lane)
	var front := line.at(car.along)
	var heading := car.rear.direction_to(front)
	var base := car.length * AXLE_SHARE
	car.rear = front - heading * base
	var overhang := (car.length - base) / 2.0 - BODY_WIDTH / 2.0
	car.heading = heading
	car.front = front + heading * overhang
	car.back = car.rear - heading * overhang
	var high := Vector3(front.x, _city.get_height_at(front) + ROAD_TOP, front.y)
	var low := Vector3(car.rear.x, _city.get_height_at(car.rear) + ROAD_TOP, car.rear.y)
	car.node.global_transform = Transform3D(Basis.looking_at(high - low), (high + low) / 2.0)
	car.rig.speed = car.speed
	car.rig.steer = clampf(-heading.angle_to(line.direction(car.along)) / 0.5, -1.0, 1.0)


func _line(of: Variant) -> PathLine:
	if not _lines.has(of):
		_lines[of] = PathLine.new(of.path if of is MovementData else of.points)
	return _lines[of]


static func _stopping(speed: float) -> float:
	return speed * speed / (2.0 * BRAKING)


static func _speed_for(room: float, speed: float) -> float:
	if room == INF:
		return INF
	return sqrt(2.0 * BRAKING * maxf(room, 0.0)) if room < speed * HEADWAY + 6.0 else INF


static func _length_of(car: Node3D) -> float:
	var longest := 0.0
	for mesh in MeshNodeUtils.find_mesh_instances(car):
		longest = maxf(longest, (mesh.transform * mesh.get_aabb()).size.z)
	return longest
