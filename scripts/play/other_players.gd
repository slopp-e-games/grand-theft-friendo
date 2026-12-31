class_name OtherPlayers
extends Node3D
## The other players' characters: where their machines say they are, on their feet, with their names over them.
## Owns: the figures, and what a player's character says about itself besides its place.

const NAME_HEIGHT := 2.0
const FASTEST := 90.0  ## metres a second; a dive with the jets on stays well under it
const DELAY_MS := 100  ## shown this late, between two updates, so nobody jerks

var kind := NetKind.new(1, NetKind.Rule.OWN)
## The session's moving things, set for each new session.
var things: NetWorld:
	set(value):
		things = value
		for body: NetBody in _figures.keys():
			_remove(body)

var _looks: Looks
var _figures: Dictionary[NetBody, WalkerFigure] = {}
var _moves: Array[TraversalMove]
var _ways: Dictionary[NetBody, TraversalLook] = {}
var _marks: Dictionary[NetBody, FitMarks] = {}
var _state := TraversalState.new()


## Characters wear `looks`, and get about by `moves`, which are only shown here.
func _init(looks: Looks, moves: Array[TraversalMove]) -> void:
	_looks = looks
	_moves = moves
	kind.steers = false
	kind.extra_bytes = 2 + TraversalState.BYTES
	kind.max_speed = FASTEST


## Hears of players' characters while it is there.
func _enter_tree() -> void:
	EventBus.subscribe(NetBodyAppeared, _on_appeared)
	EventBus.subscribe(NetBodyVanished, _on_vanished)
	set_physics_process(false)


## Stops hearing of them.
func _exit_tree() -> void:
	EventBus.unsubscribe(NetBodyAppeared, _on_appeared)
	EventBus.unsubscribe(NetBodyVanished, _on_vanished)


## Writes our own character down for the others: place, how it is turned, speed, and [look, on the ground and how
## crouched, how it gets about].
func tell(walker: ThirdPersonWalker, look: int, way: TraversalState) -> void:
	var state := things.own(kind).state
	state.position = walker.global_position
	state.rotation = way.attitude if way.move > 0 else Quaternion(Vector3.UP, walker.figure.facing)
	state.velocity = walker.velocity
	state.extra = PackedByteArray([look, (1 if walker.grounded else 0) | (2 if walker.is_crouched() else 0)]) + way.to_bytes(walker.global_position)


## Every other player in sight of the network: their name -> where they are shown.
func places() -> Dictionary[String, Vector3]:
	var out: Dictionary[String, Vector3] = {}
	for body in _figures:
		out[_name_of(body)] = _figures[body].global_position
	return out


## How every other player in sight gets about just now: their name -> the number of the move, 0 on foot, and what a line
## of theirs holds on to.
func ways() -> Dictionary[String, Array]:
	var out: Dictionary[String, Array] = {}
	for body in _figures:
		_state.from_bytes(body.state.extra, 2, body.state.position)
		out[_name_of(body)] = [_state.move, _state.anchor]
	return out


## What every other player in sight can be seen to have fitted: their name -> the ids.
func fitted() -> Dictionary[String, Array]:
	var out: Dictionary[String, Array] = {}
	for body in _marks:
		out[_name_of(body)] = _marks[body].shown()
	return out


## Moves the figures; only runs while there are any.
func _physics_process(delta: float) -> void:
	for body in _figures:
		var figure := _figures[body]
		var shown := body.view(things.now(), DELAY_MS)
		figure.global_position = shown.position
		var how := shown.extra[1]
		_state.from_bytes(shown.extra, 2, shown.position)
		_state.attitude = shown.rotation
		_state.velocity = shown.velocity
		_ways[body].show(_state, delta)
		_marks[body].show(_state)
		figure.tick(delta, shown.rotation.get_euler().y, how & 1 != 0, 1.0 if how & 2 != 0 else 0.0, 0.0)


## Somebody's character is there now.
func _on_appeared(event: NetBodyAppeared) -> void:
	if event.world != things or event.body.kind != kind or _figures.has(event.body):
		return
	var body := event.body
	var figure := WalkerFigure.new()
	add_child(figure)
	_looks.dress(figure, body.state.extra[0])
	figure.global_position = body.state.position
	figure.facing = body.state.rotation.get_euler().y
	figure.fit(1.0)
	var label := Label3D.new()
	label.text = _name_of(body)
	label.position.y = NAME_HEIGHT
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = 0.007
	label.outline_size = 10
	label.layers = Looks.LAYER
	figure.add_child(label)
	_figures[body] = figure
	_ways[body] = TraversalLook.new(figure, _moves)
	_marks[body] = FitMarks.new(figure, _moves)
	set_physics_process(true)


## They are gone, or silent for too long.
func _on_vanished(event: NetBodyVanished) -> void:
	if event.world == things and _figures.has(event.body):
		_remove(event.body)


## Takes one figure away.
func _remove(body: NetBody) -> void:
	_figures[body].queue_free()
	_figures.erase(body)
	_ways.erase(body)
	_marks.erase(body)
	set_physics_process(not _figures.is_empty())


## What a player calls themselves.
func _name_of(body: NetBody) -> String:
	var player := things.session.player(body.index)
	return player.name if player != null else ""
