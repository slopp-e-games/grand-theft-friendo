class_name LaneFlow
extends AnimationPlayer
## The cars of one lane, driven by one looped animation: no script runs while they drive, and the same moment of the
## clock puts every car in the same place on every computer. Owns: where each car is along the lane at which time.
## Cars come out of one end of the line and vanish at the other, so both belong out of sight.

const HOP := 0.002  ## seconds that the jump from the end back to the start takes

var line := PackedVector3Array()
var length := 0.0
var starts := PackedFloat32Array()  ## metres along the line at 0 on the clock, car by car
var pace := 0.0  ## metres a second in a lane that cruises

var _far := PackedFloat32Array()  ## metres along the line to each of its points
var _animation := Animation.new()


## A lane along `points`, its corners rounded to `radius` metres.
func _init(points: PackedVector3Array, radius := 7.0) -> void:
	line = rounded(points, radius)
	for i in line.size():
		_far.append(length)
		if i + 1 < line.size():
			length += line[i].distance_to(line[i + 1])
	callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS


## Cars that keep moving at `speed`; `from` holds the metres along the line each is at when the clock is 0.
func cruise(cars: Array[Node3D], from: PackedFloat32Array, speed: float) -> void:
	starts = from
	pace = speed
	_animation.length = length / speed
	for i in cars.size():
		var keys: Array[Vector2] = [Vector2(0.0, starts[i])]  # time, metres along
		for far in _far:
			if far > starts[i]:
				keys.append(Vector2((far - starts[i]) / speed, far))
		keys.append(Vector2((length - starts[i]) / speed + HOP, 0.0))
		for far in _far:
			if far > 0.0 and far < starts[i]:
				keys.append(Vector2((length - starts[i] + far) / speed, far))
		keys.append(Vector2(_animation.length, starts[i]))
		_drive(cars[i], keys)
	_start()


## Cars in a jam: every `beat` seconds each moves up by the same bit, the first one first. `from` as in `cruise`, the
## last car first.
func crawl(cars: Array[Node3D], from: PackedFloat32Array, beat: float) -> void:
	starts = from
	var count := cars.size()
	var place := length / count
	var moving := beat * 0.42
	_animation.length = beat * count
	for i in count:
		var late := (beat - moving) * 0.96 * (1.0 - (i + 1.0) / count)
		var start := starts[i]
		var keys: Array[Vector2] = [Vector2(0.0, start)]
		for step in count:
			for k in 7:
				var far := start + place * (step + smoothstep(0.0, 1.0, k / 6.0))
				var at := beat * step + late + moving * k / 6.0
				if keys[-1].y < length and far >= length:
					keys.append(Vector2(lerpf(keys[-1].x, at, inverse_lerp(keys[-1].y, far, length)), length))
					keys.append(Vector2(keys[-1].x + HOP, 0.0))
				keys.append(Vector2(at, far))
		for k in keys.size():
			if keys[k].y > length + 0.001:
				keys[k].y -= length
		keys.append(Vector2(_animation.length, start))
		_drive(cars[i], keys)
	_start()


## Puts the lane where it is at this moment of the clock.
func set_clock(seconds: float) -> void:
	seek(fposmod(seconds, _animation.length), true)


## Where the line is after so many metres, facing along it (nose to -Z).
func at(far: float) -> Transform3D:
	far = clampf(far, 0.0, length)
	var i := clampi(_far.bsearch(far, false) - 1, 0, line.size() - 2)
	var part := (far - _far[i]) / maxf(_far[i + 1] - _far[i], 0.0001)
	return Transform3D(_facing(i).slerp(_facing(i + 1), part), line[i].lerp(line[i + 1], part))


## `points` with every corner turned into an arc.
static func rounded(points: PackedVector3Array, radius: float) -> PackedVector3Array:
	var out := PackedVector3Array([points[0]])
	for i in range(1, points.size() - 1):
		var back := points[i].direction_to(points[i - 1])
		var on := points[i].direction_to(points[i + 1])
		var turn := PI - back.angle_to(on)
		if turn < 0.3:
			out.append(points[i])
			continue
		var cut := minf(radius * tan(turn / 2.0), minf(points[i].distance_to(points[i - 1]), points[i].distance_to(points[i + 1])) * 0.49)
		var from := points[i] + back * cut
		var to := points[i] + on * cut
		for k in 9:
			var part := k / 8.0
			out.append(from.lerp(points[i], part).lerp(points[i].lerp(to, part), part))
	out.append(points[-1])
	return out


## Which way the line goes at one of its points.
func _facing(index: int) -> Basis:
	var way := line[mini(index + 1, line.size() - 1)] - line[maxi(index - 1, 0)]
	if index > 0 and index < line.size() - 1:
		way = line[index - 1].direction_to(line[index]) + line[index].direction_to(line[index + 1])
	return Basis.looking_at(way)


## One car's track: `keys` are [seconds, metres along]. A car's `rig` meta is what turns its wheels.
func _drive(car: Node3D, keys: Array[Vector2]) -> void:
	var path := NodePath(car.name)
	var place := _animation.add_track(Animation.TYPE_POSITION_3D)
	_animation.track_set_path(place, path)
	var turn := _animation.add_track(Animation.TYPE_ROTATION_3D)
	_animation.track_set_path(turn, path)
	for key in keys:
		var there := at(key.y)
		_animation.position_track_insert_key(place, key.x, there.origin)
		_animation.rotation_track_insert_key(turn, key.x, there.basis.get_rotation_quaternion())
	if not car.has_meta(&"rig"):
		return
	var wheels := _animation.add_track(Animation.TYPE_VALUE)
	_animation.track_set_path(wheels, NodePath("%s/%s:speed" % [car.name, car.get_path_to(car.get_meta(&"rig"))]))  # Car7/sedan/Rig:speed
	for i in keys.size() - 1:
		var seconds := keys[i + 1].x - keys[i].x
		if seconds > HOP * 2.0:
			_animation.track_insert_key(wheels, keys[i].x + seconds / 2.0, maxf(keys[i + 1].y - keys[i].y, 0.0) / seconds)


## Plays from the start.
func _start() -> void:
	_animation.loop_mode = Animation.LOOP_LINEAR
	var library := AnimationLibrary.new()
	library.add_animation(&"drive", _animation)
	add_animation_library(&"", library)
	play(&"drive")
