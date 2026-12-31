class_name CityPlay
extends Node3D
## Someone to play as, and the others in the same place (`PlayPlace`: the city, or the Decks' block). When it stands,
## a character steps onto a sidewalk near its middle; whoever plays in the same city on the same network and comes near is in the same world from then on,
## without anybody joining anything, until they are far apart again. Owns: which parts there are and how they are
## wired. Being online is a setting, on unless the player turns it off (Esc, Network).
##
## For one run, after `--`: `online=false`, `view=fly` for the flying camera, `name=Ana`, `at=X,Z` or `at=X,Z,DEGREES`
## (with a height, `at=X,Z,DEGREES,Y`),
## `look=2` for which of the people to be, `colour=0` for the paint, `fitted=loft,grapple` for what is in the slots
## (`fitted=everything` for all moves at once), which is not kept then.

const ONLINE := &"network.online"
## Raise the number when what is sent changes: only the same text meets.
const NETWORK_VERSION := 5
const MEET_M := 50.0
const PART_M := 90.0
const PART_AFTER_S := 8.0  ## beyond that for so long, so that flying past is one meeting and not one on every pass
const FELL_OUT_M := 30.0  ## under everything there is
const STEP_M := 1.0  ## walked before the others on the network hear of it
const PLACES: Dictionary[String, String] = {"the city": "res://scenes/city.tscn", "the Decks": "res://scenes/decks.tscn"}

var world := OpenWorld.new()
var changes := WorldChanges.new(world)
var nearby := NearbyPlay.new(world)
var paint := SprayPaint.new(world, changes)
var cans := TrashCans.new(changes)
var others: OtherPlayers
var walker := ThirdPersonWalker.new()
var traversal := Ways.of_getting_about()
var loadout: Loadout
var store: StoreVisit
var things: NetWorld

var _args := KeyValueArgs.parse()
var _keys := PlayInput.new()
var _looks := Looks.new(traversal.moves())
var _look := 0
var _colour := 0
var _told_at := Vector3.INF
var _stood_at := Vector3.ZERO  ## the last place but one that the feet were on
var _bounds := AABB()
var _menu: DefaultPauseMenu
var _here := Label.new()
var _marks: FitMarks

@onready var _place: PlayPlace = get_parent()
@onready var _fly: FreeFlyCamera = $"../Camera"


## Waits for the place to stand.
func _ready() -> void:
	set_physics_process(false)
	_place.finished.connect(_start)


## Puts everything in place, the network last.
func _start() -> void:
	_bounds = _place.bounds()
	_look = int(KeyValueArgs.number(_args, &"look", randi() % _looks.count()))
	_colour = int(KeyValueArgs.number(_args, &"colour", randi() % SprayPaint.COLOURS.size()))
	others = OtherPlayers.new(_looks, traversal.moves())
	_step_onto_the_street()
	add_child(paint)
	add_child(others)
	_show_who_is_here()
	EventBus.subscribe(OpenWorldSessionChanged, _on_session_changed)
	EventBus.subscribe(NetPlayerJoined, _on_roster_changed)
	EventBus.subscribe(NetPlayerLeft, _on_roster_changed)
	EventBus.subscribe(SettingChanged, _on_setting_changed)
	await _dress_up()
	world.game = "friendo/%d/%s" % [NETWORK_VERSION, _place.place_name()]  # friendo/1/31/400
	world.player_name = _args.get(&"name", "Player %d" % (randi() % 900 + 100))  # Player 412
	changes.check = _is_possible
	nearby.meet_m = MEET_M
	nearby.part_m = PART_M
	nearby.part_after_s = PART_AFTER_S
	add_child(world)
	add_child(cans)
	_place.put_out(cans)
	var rails := PlaceRails.new()
	add_child(rails)
	rails.lay(_place)
	_add_menu()
	_keys.spray.just_triggered.connect(spray)
	_keys.kick.just_triggered.connect(kick)
	_keys.change_view.just_triggered.connect(_on_change_view)
	_keys.enable()
	traversal.enable()
	set_physics_process(true)
	nearby.on = _menu.store.get_value(ONLINE) if not _args.has(&"online") else _args[&"online"] == "true"
	if _args.get(&"view", "") == "fly":
		change_view()
	# The release's test looks for this line.
	print("CityPlay: ready, online: %s, bodies: %s" % [nearby.on, physics_engine()])  # CityPlay: ready, online: true, bodies: JoltPhysicsDirectBodyState3D


## Leaves nothing listening.
func _exit_tree() -> void:
	_looks.finish()
	EventBus.unsubscribe(OpenWorldSessionChanged, _on_session_changed)
	EventBus.unsubscribe(NetPlayerJoined, _on_roster_changed)
	EventBus.unsubscribe(NetPlayerLeft, _on_roster_changed)
	EventBus.unsubscribe(SettingChanged, _on_setting_changed)
	EventBus.unsubscribe(LoadoutChanged, _on_loadout_changed)
	if loadout != null:
		loadout.finish()
	_keys.disable()
	traversal.disable()


## Tells the others where we are; those outside our session only after a step. Fetches back who fell out of the place.
func _physics_process(_delta: float) -> void:
	others.tell(walker, _look, traversal.state)
	_marks.show(traversal.state)
	if walker.global_position.y < _bounds.position.y - FELL_OUT_M:
		# Through a gap in what is solid: back to where the feet last were.
		walker.velocity = Vector3.ZERO
		traversal.stop()
		_stand(_stood_at)
	if walker.global_position.distance_to(_told_at) >= STEP_M:
		if walker.grounded:
			_stood_at = _told_at if _told_at.is_finite() else walker.global_position
		_told_at = walker.global_position
		nearby.move_to(_told_at)


## Stamps the wall in front of the character, or on skates or the board the one it goes past. False where there is none.
func spray() -> bool:
	if not walker.can_process():
		return false
	var ride := traversal.current as StreetRide
	return ride.spray(paint, _colour) if ride != null else paint.spray(walker, _colour)


## Kicks the loose thing in front of the character. False where there is none.
func kick() -> bool:
	return walker.can_process() and Kick.at_what_is_near(walker)


## Which physics engine really moves things, by what it hands out for a body.
func physics_engine() -> String:
	return PhysicsServer3D.body_get_direct_state(walker.get_rid()).get_class()


## Goes from the character to the flying camera or back. The character stands where it was meanwhile.
func change_view() -> void:
	if _fly.enabled:
		_fly.enabled = false
		walker.process_mode = Node.PROCESS_MODE_INHERIT
		walker.camera.make_current()
	else:
		if traversal.current is PaintEyes:
			traversal.stop()
		walker.process_mode = Node.PROCESS_MODE_DISABLED
		_fly.align_to(walker.camera)
		_fly.enabled = true


# --- Setting up ---


## A place on a sidewalk near the middle, or where the run was told.
func _step_onto_the_street() -> void:
	walker.disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
	_fly.enabled = false
	walker.mover = traversal
	add_child(walker)
	_looks.dress(walker.figure, _look)
	if _args.has(&"at"):
		var spot := (_args[&"at"] as String).split_floats(",")
		_stand(Vector3(spot[0], spot[3] if spot.size() > 3 else _place.ground_at(Vector2(spot[0], spot[1])), spot[1]))
		walker.face(Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(spot[2]) if spot.size() > 2 else 0.0))
		return
	for spot in _place.start_spots():
		if _stand(spot):
			return


## Stands the character on the ground there. False where there is no room.
func _stand(spot: Vector3) -> bool:
	return walker.stand_at(spot + Vector3.UP * 0.2, 1.0)


## What the player has fitted, from last time or as this run was told, the stores' screens, and what shows of it all.
func _dress_up() -> void:
	for move in traversal.moves():
		if move is PaintEyes:
			(move as PaintEyes).paint = paint
	_marks = FitMarks.new(walker.figure, traversal.moves())
	EventBus.subscribe(LoadoutChanged, _on_loadout_changed)
	loadout = Loadout.new(PersistenceService.default_service(), not _args.has(&"fitted"))
	if _args.has(&"fitted"):
		var told: String = _args[&"fitted"]
		loadout.take(told.split(",", false), told == "everything")
	else:
		await loadout.recall()
	store = StoreVisit.new(walker, traversal, loadout)
	add_child(store)
	add_child(FitHud.new())


## The toolkit's Esc menu, with a tab for being online.
func _add_menu() -> void:
	var online := SettingDef.toggle(ONLINE, true).labelled("Play with others on this network", "network")
	_menu = DefaultPauseMenu.new([online])
	add_child(_menu)
	var box := VBoxContainer.new()
	var toggle := CheckButton.new()
	toggle.text = online.label
	box.add_child(toggle)
	var note := Label.new()
	note.text = "Anyone in the same city who comes near is in your world, and you in theirs. Off, the game opens no port and sends nothing. It never goes further than your own network."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.theme_type_variation = UiBaseTheme.NOTE
	box.add_child(note)
	var binding := SettingBinding.new(_menu.store)
	box.add_child(binding)
	binding.bind_toggle(toggle, ONLINE)
	_menu.menu.register_tab("Network", box)
	_menu.menu.register_tab("Place", _places())
	_menu.menu.register_tab("Augments", SlotList.new(loadout))


## A button for every other place to walk around in.
func _places() -> Control:
	var box := VBoxContainer.new()
	for title in PLACES:
		if PLACES[title] == _place.scene_file_path:
			continue
		var button := Button.new()
		button.text = "Go to %s" % title  # Go to the Decks
		button.pressed.connect(go_to.bind(PLACES[title]))
		box.add_child(button)
	return box


## Leaves this place for another. Whoever was in our world has left it; the menu goes first, so nothing stays paused.
func go_to(scene: String) -> void:
	_menu.router.close_menu()
	get_tree().change_scene_to_file(scene)


## One line in the corner: who is in this world.
func _show_who_is_here() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_here.position = Vector2(16.0, 12.0)
	_here.add_theme_constant_override(&"outline_size", 6)
	_here.add_theme_color_override(&"font_outline_color", Color.BLACK)
	layer.add_child(_here)


# --- What happens ---


## Another session: ours again, or theirs. Everything that moves starts afresh in it; what changed for good comes
## along by itself (`WorldChanges`).
func _on_session_changed(event: OpenWorldSessionChanged) -> void:
	if event.world != world:
		return
	if things != null:
		things.queue_free()
	things = NetWorld.new(event.session, [others.kind, cans.loose.kind])
	add_child(things)
	others.things = things
	others.tell(walker, _look, traversal.state)
	cans.loose.things = things
	nearby.things = things
	_place.set_clock(event.session.clock.now() / 1000.0)
	_write_who_is_here()


## Somebody came or went.
func _on_roster_changed(event: RefCounted) -> void:
	if event.get(&"session") == world.session:
		_write_who_is_here()


## The player turned being online on or off.
func _on_setting_changed(event: SettingChanged) -> void:
	if event.key == ONLINE and is_physics_processing():
		nearby.on = event.value
		_write_who_is_here()


## Something went in or came out: the moves that go with it work from now on, or don't.
func _on_loadout_changed(event: LoadoutChanged) -> void:
	if event.loadout == loadout or loadout == null:
		Ways.hold_back(traversal, not event.loadout.everything)
		event.loadout.give_moves(traversal)


## Keeps the line in the corner true.
func _write_who_is_here() -> void:
	var names := PackedStringArray()
	for player in world.session.players():
		if player.id != world.session.my_id:
			names.append(player.name)
	_here.text = "Alone" if names.is_empty() else "With %s" % ", ".join(names)  # With Ana, Bo


## Host: whether a change somebody asks for can happen in this city.
func _is_possible(_from_id: int, key: int, data: PackedByteArray) -> bool:
	var stamp := SprayPaint.read(data)
	if not stamp.is_empty():
		return key > 0xFFFFFFFF and _bounds.has_point(stamp[0])
	return data.is_empty() and key > 0xFFFFFFFF or cans.is_possible(key, data, _bounds)


## The key for it, except while a menu has the keyboard.
func _on_change_view() -> void:
	if can_process():
		change_view()
