extends Node
## Plays the game by script, for `test_together.py` and the film: does what the lines of a text file say, one after
## the other, through the same calls that the keys end in, and prints what this copy of the game has in its world.
##
## `godot --path . res://tools/together/play.tscn -- script=/tmp/ana.txt name=Ana at=12,40`. Lines may be added to
## the file while it runs:
##   walk X Z, run X Z    straight there, looking where it goes
##   look DEGREES [DOWN]  turns the view, 0 to the north (-Z)
##   look_at X Y Z        turns the view to a place
##   stick X Y            holds the stick there, x to the right and y forward as the view sees it; stick 0 0 lets go
##   hold up|down|fast, loose up|down|fast    Jump, Crouch and Run
##   press MOVE, release MOVE    the key of a way to get about (`scripts/play/ways.gd`), such as wingsuit
##   until ground|air|over Y|under Y|move MOVE    waits for it, 20 seconds at most
##   put X Y Z            there at once, for a film's next scene
##   push X Z SECONDS     holds the stick toward a place for that long, whatever carries the character
##   jump                 taps Jump
##   store, fit THING, done    opens the store one stands in, presses the button of a thing it has, goes out again
##   spray, kick, wait SECONDS, online true|false, fly, cut (the film ends), quit
## Every line it prints starts with LAB and holds JSON: `at` ten times a second, `done` after each line of the file,
## and `state` for `tell`: every stamp, and every can that isn't where the city put it.

const TURN_SPEED := 2.2  ## radians a second at most
const NEAR_ENOUGH := 0.12
const LOG_MS := 100

var is_over := false  ## for the film

var _place: PlayPlace
var _play: CityPlay
var _path := ""
var _next := 0  ## line of the file
var _now := PackedStringArray()
var _doing_s := 0.0
var _logged_ms := 0
var _view := Vector2.ZERO  ## yaw and pitch asked for
var _push := Vector2.ZERO
var _held: Dictionary[String, bool] = {}
var _home: Dictionary[int, Transform3D] = {}


## Waits for the city, then takes over the character.
func _ready() -> void:
	_path = KeyValueArgs.parse().get(&"script", "")
	_place = get_child(0)
	_play = _place.get_node(^"Play")
	set_physics_process(false)
	_place.finished.connect(_start, CONNECT_DEFERRED)


## The keys and the mouse no longer reach the character.
func _start() -> void:
	_play.walker.set_physics_process(false)
	_view = Vector2(_play.walker.orbit.yaw, -_play.walker.orbit.pitch)
	for number in _play.cans.cans.size():
		_home[number] = _play.cans.cans[number].global_transform
	_say({"event": "ready", "physics": _play.physics_engine(),
			"city": _place.fingerprint(), "cans": _home.values().map(func(place: Transform3D) -> Array: return _round(place.origin))})
	set_physics_process(true)


## One step of the script.
func _physics_process(delta: float) -> void:
	_doing_s += delta
	if _now.is_empty():
		_read_next()
	var target := _play.walker.global_position
	var running := false
	_play.walker.vaulting = _held.get("up", false)
	match _now[0] if not _now.is_empty() else "":
		"walk", "run":
			target = Vector3(_now[1].to_float(), target.y, _now[2].to_float())
			running = _now[0] == "run"
			var ahead := _flat(target - _play.walker.global_position)
			if ahead.length() > 1.5:
				_view.x = atan2(-ahead.x, -ahead.z)
			if ahead.length() < NEAR_ENOUGH or _doing_s > 60.0:
				_finish()
		"look":
			_view = Vector2(deg_to_rad(_now[1].to_float()), -deg_to_rad(_now[2].to_float()) if _now.size() > 2 else _view.y)
			if _is_turned():
				_finish()
		"look_at":
			var way := Vector3(_now[1].to_float(), _now[2].to_float(), _now[3].to_float()) - _play.walker.camera.global_position
			_view = Vector2(atan2(-way.x, -way.z), asin(way.normalized().y))
			if _is_turned() or _doing_s > 5.0:
				_finish()
		"wait":
			if _doing_s >= _now[1].to_float():
				_finish()
		"stick":
			_push = Vector2(_now[1].to_float(), _now[2].to_float())
			_finish()
		"hold", "loose":
			_held[_now[1]] = _now[0] == "hold"
			_finish()
		"press":
			_play.traversal.press(_now[1])
			_finish({"move": _move()})
		"release":
			_play.traversal.release(_now[1])
			_finish({"move": _move()})
		"until":
			if _is_so(_now) or _doing_s > 20.0:
				_finish()
		"put":
			_play.traversal.stop()
			_play.walker.velocity = Vector3.ZERO
			_play.walker.grounded = false
			_play.walker.global_position = Vector3(_now[1].to_float(), _now[2].to_float(), _now[3].to_float())
			_play.walker.orbit.snap_to_target()
			_finish()
		"push":
			target = Vector3(_now[1].to_float(), target.y, _now[2].to_float())
			_view.x = atan2(-(target - _play.walker.global_position).x, -(target - _play.walker.global_position).z)
			if _doing_s >= _now[3].to_float():
				_finish()
		"jump":
			_play.walker.vaulting = true
			if not _play.walker.is_carried():
				_play.walker.jump()
			_finish()
		"store":
			_play.store.open()
			_finish({"open": _play.store.screen != null})
		"fit":
			(_play.store.screen._rows[StringName(_now[1])] as Button).pressed.emit()
			_finish({"fitted": _play.loadout.ids()})
		"done":
			_play.store.close()
			_finish()
		"spray":
			_finish({"sprayed": _play.spray()})
		"kick":
			_finish({"kicked": _play.kick()})
		"online":
			_play._menu.store.set_value(CityPlay.ONLINE, _now[1] == "true")
			_finish()
		"fly":
			_play.change_view()
			_finish()
		"cut":
			is_over = true
			_finish()
		"tell":
			_say(_state())
			_finish()
		"quit":
			get_tree().quit()
	_turn(delta)
	var way := _flat(target - _play.walker.global_position)
	var pushed := Basis(Vector3.UP, _play.walker.view_yaw()) * Vector3(_push.x, 0.0, -_push.y)
	_play.walker.crouch(_held.get("down", false), delta)
	_play.walker.walk(way.normalized() if way.length() > NEAR_ENOUGH else pushed, running or _held.get("fast", false), delta)
	if Time.get_ticks_msec() - _logged_ms >= LOG_MS:
		_logged_ms = Time.get_ticks_msec()
		_log()


## Whether what `until` waits for is so.
func _is_so(line: PackedStringArray) -> bool:
	var walker := _play.walker
	match line[1]:
		"ground":
			return walker.grounded and _move() == ""
		"air":
			return not walker.grounded
		"over":
			return walker.global_position.y > line[2].to_float()
		"under":
			return walker.global_position.y < line[2].to_float()
	return _move() == line[2]


## The way of getting about in use, empty on foot.
func _move() -> String:
	return _play.traversal.current.id if _play.traversal.current != null else ""


## Takes up the next line of the file, if there is one yet.
func _read_next() -> void:
	var lines := FileAccess.get_file_as_string(_path).split("\n", false)
	if _next < lines.size():
		_now = lines[_next].split(" ", false)
		_next += 1
		_doing_s = 0.0


## The line is done.
func _finish(more := {}) -> void:
	_say({"event": "done", "line": _next, "what": " ".join(_now)}.merged(more))
	_now = PackedStringArray()


## Turns the view toward where it should be, the way a hand on a mouse does.
func _turn(delta: float) -> void:
	var walker := _play.walker
	var off := Vector2(angle_difference(walker.orbit.yaw, _view.x), _view.y + walker.orbit.pitch)
	var step := (off * 6.0).limit_length(TURN_SPEED) * delta
	walker._turn(Vector2(-step.x, -step.y))


## Whether the view is where it should be.
func _is_turned() -> bool:
	var orbit := _play.walker.orbit
	return absf(angle_difference(orbit.yaw, _view.x)) < 0.02 and absf(_view.y + orbit.pitch) < 0.03


# --- What it says ---


## Who is here, where everybody is, and every can that is on the move.
func _log() -> void:
	var session := _play.world.session
	var others := {}
	var shown := _play.others.places()
	for player_name in shown:
		others[player_name] = _round(shown[player_name])
	var poses := {}
	for body in _play.others._figures:
		poses[_play.others._name_of(body)] = _play.others._figures[body].acts.keys()
	var moving := {}
	for number in _play.cans.cans.size():
		if _play.cans.loose.mover_of(number) != LooseThings.Mover.NOBODY:
			moving[number] = [_round(_play.cans.cans[number].global_position), _play.cans.loose.mover_of(number)]
	_say({"event": "at", "t": _play.things.now(), "place": _round(_play.walker.global_position), "id": session.my_id,
			"session": str(session.session_id), "players": session.players().size(), "others": others, "poses": poses, "moving": moving,
			"stamps": _play.paint.stamps().size(), "worlds": _play.world.games().size(), "port": session.port(),
			"move": _move(), "seen": _seen(), "wears": _play.others.fitted(), "hangs_on": _round(_play.traversal.state.anchor), "looking": _play.world.is_looking(), "running": _play.world.is_processing()})


## How the others get about, as this game shows them: name -> [number of the move, what a line hangs on].
func _seen() -> Dictionary:
	var out := {}
	var ways := _play.others.ways()
	for player_name in ways:
		out[player_name] = [ways[player_name][0], _round(ways[player_name][1])]
	return out


## The whole changed world: stamps as they are drawn, cans as the physics has them. In the Decks the jam's cars too.
func _state() -> Dictionary:
	var stamps := {}
	for decal: Decal in _play.paint.find_children("*", "Decal", false, false):
		if not decal.is_queued_for_deletion():
			stamps[str(_play.paint._stamps.find_key(decal))] = [_exact(decal.global_position), _exact(decal.global_basis.y),
					decal.modulate.to_html()]
	var cans := {}
	for number in _play.cans.cans.size():
		var can := _play.cans.cans[number]
		if can.global_position.distance_to(_home[number].origin) > 0.02 or can.global_basis.y.dot(_home[number].basis.y) < 0.999:
			var turned := can.global_basis.get_rotation_quaternion()
			cans[number] = {"place": _exact(can.global_position), "turned": [turned.x, turned.y, turned.z, turned.w],
					"asleep": can.sleeping, "mover": _play.cans.loose.mover_of(number)}
	var jam := (_place as DecksBlock).jam().map(_exact) if _place is DecksBlock else []
	return {"event": "state", "stamps": stamps, "cans": cans, "t": _play.things.now(), "jam": jam}


## Level, without the height.
static func _flat(way: Vector3) -> Vector3:
	return Vector3(way.x, 0.0, way.z)


## For the running log.
static func _round(at: Vector3) -> Array:
	return [snappedf(at.x, 0.01), snappedf(at.y, 0.01), snappedf(at.z, 0.01)]


## For comparing two games.
static func _exact(at: Vector3) -> Array:
	return [at.x, at.y, at.z]


## One line for the script that runs this.
static func _say(line: Dictionary) -> void:
	print("LAB ", JSON.stringify(line))  # LAB {"event":"done","line":3,"what":"spray"}
