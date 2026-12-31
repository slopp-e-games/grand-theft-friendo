extends Node
## Goes to the clinic and the gear shop on the Decks as a player does, and says whether each step came out right.
## Without a window:
##
##   godot --headless --fixed-fps 60 res://tools/stores/test_stores.tscn -- online=false
##
## In at the doors on foot, on skates and on the board, the buttons, what works afterwards, Esc, up to the fast road
## with either set, and what a bodega hands over. Ends with code 0 when all of it is right.

const TICK := 1.0 / 60.0
const Y := DecksPlan.DECK + DecksPlan.CURB
const SWAP_S := 10.0  ## from the door of a store, for somebody who knows what they want

@onready var _place: DecksBlock = $Decks
@onready var _play: CityPlay = $Decks/Play

var _failed := 0


## Waits for the block.
func _ready() -> void:
	_place.finished.connect(_try_all, CONNECT_DEFERRED)


## One after the other.
func _try_all() -> void:
	while not _play.is_physics_processing():
		await get_tree().physics_frame
	var walker := _play.walker
	walker.set_physics_process(false)
	_say("a new player has every move", _play.loadout.everything and _works(["flight", "web_swing", "paint_eyes", "grapple", "parachute", "wingsuit", "jetpack"]))
	var clinic := DeckStores.CLINIC_Z
	var gear := DeckStores.GEAR_Z
	walker.stand_at(Vector3(-19.0, Y, clinic), PI / 2.0)
	await _walk(Vector3.ZERO, 0.3)
	_play.store.open()
	_say("no store, no screen", _play.store.screen == null)

	await _walk(Vector3.LEFT, 2.6)
	_say("on foot into the clinic", _is_in(clinic, -1.0))
	await _fit(&"loft")
	_say("the Loft alone works", _works(["flight"]))
	await _fit(&"paint_eyes")
	_say("and Paint Eyes beside it", _works(["flight", "paint_eyes"]))
	_play.store.open()
	InterfaceStack.close_top()
	_say("Esc closes the screen and nothing else", _play.store.screen == null and walker.can_process())
	await _walk(Vector3.RIGHT, 3.2)
	_play.store.open()
	_say("outside it is over", _play.store.screen == null)
	walker.stand_at(Vector3(0, Y, -15.9), 0.5)
	await _walk(Vector3.ZERO, 0.3)
	_play.traversal.press(&"flight")
	_say("flown up to the fast road", await _rise(&"flight", 12.0))

	_play.traversal.stop()
	walker.stand_at(Vector3(19.0, Y, gear), -PI / 2.0)
	await _walk(Vector3.ZERO, 0.3)
	var came := Time.get_ticks_msec()
	await _walk(Vector3.RIGHT, 2.6)
	_say("on foot into the gear shop", _is_in(gear, 1.0))
	await _fit(&"wingpack")
	_say("the Wingpack is in and the Loft is out", _works(["paint_eyes", "parachute", "wingsuit", "jetpack"]))
	_say("a swap takes under %.0f seconds" % SWAP_S, Time.get_ticks_msec() - came < SWAP_S * 1000.0)  # a swap takes under 10 seconds
	for ride: StringName in [&"skates", &"board"]:
		walker.stand_at(Vector3(18.0, Y, gear), 0.0)
		await _ride(ride, Vector3.RIGHT, 1.6)
		var inside := _is_in(gear, 1.0)
		await _ride(ride, Vector3.LEFT, 2.0)
		_say("in and out on the %s" % ride, inside and walker.global_position.x < 20.0 and walker.global_position.y > Y - 0.3)  # in and out on the skates
	walker.stand_at(Vector3(0, Y, 36.2), 0.5)
	await _walk(Vector3.ZERO, 0.3)
	await _walk(Vector3(0, 0, 1), 0.9)
	_play.store.open()
	_say("the bodega hands something over", _play.store.screen == null and _play.store._hint.text.ends_with("On the house."))
	await _walk(Vector3(0, 0, -1), 1.2)
	walker.vaulting = true
	walker.jump()
	await _walk(Vector3.ZERO, 0.3)
	_play.traversal.press(&"jetpack")
	_say("up to the fast road on one tank", await _rise(&"jetpack", 6.0))
	get_tree().quit(1 if _failed > 0 else 0)


## Whether the player stands on the floor of the room at `z`, well past its front.
func _is_in(z: float, side: float) -> bool:
	var at := _play.walker.global_position
	return absf(at.y - Y) < 0.2 and at.x * side > DecksPlan.DECK_WALL + 1.5 and absf(at.z - z) < DeckStores.WIDE / 2.0


## Opens the store that the player stands in, presses the button of one thing, and goes on.
func _fit(id: StringName) -> void:
	_play.walker.input.use.just_triggered.emit()
	if _play.store.screen == null:
		_say("the store opens for %s" % id, false)  # the store opens for loft
		return
	(_play.store.screen._rows[id] as Button).pressed.emit()
	await _walk(Vector3.ZERO, TICK)
	_play.store.screen.done.pressed.emit()
	await _walk(Vector3.ZERO, TICK)


## Goes that way for so long.
func _walk(way: Vector3, seconds: float) -> void:
	for tick in ceili(seconds / TICK):
		await get_tree().physics_frame
		_play.walker.walk(way, false, TICK)


## Puts it on, goes that way for so long, and takes it off again.
func _ride(ride: StringName, way: Vector3, seconds: float) -> void:
	_play.walker.face(way)
	await _walk(Vector3.ZERO, 0.3)
	_play.traversal.press(ride)
	await _walk(way, seconds)
	_play.traversal.press(ride)
	_play.walker.velocity = Vector3.ZERO
	await _walk(Vector3.ZERO, 0.5)


## Holds up until the character is over the fast road, or the time is over, or the move is.
func _rise(move: StringName, seconds: float) -> bool:
	_play.walker.vaulting = true
	for tick in ceili(seconds / TICK):
		await _walk(Vector3.ZERO, TICK)
		if _play.walker.global_position.y > DecksPlan.FAST + 1.0:
			break
	_play.walker.vaulting = false
	print("  %s: %.1f m up" % [move, _play.walker.global_position.y])  #   jetpack: 29.0 m up
	_play.traversal.release(move)
	return _play.walker.global_position.y > DecksPlan.FAST + 1.0


## Whether these moves work and no other that comes from a store.
func _works(wanted: Array) -> bool:
	for fitting in Fitting.all():
		for move in fitting.moves:
			if _play.traversal.has(move) != wanted.has(String(move)):
				return false
	return true


## Says how one of them went.
func _say(what: String, ok: bool) -> void:
	_failed += 0 if ok else 1
	print("%s: %s" % ["ok" if ok else "FAILED", what])  # ok: on foot into the clinic
