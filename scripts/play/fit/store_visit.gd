class_name StoreVisit
extends CanvasLayer
## The player at a store: the line that says so, and the store's screen while they look at what it has. The world goes
## on meanwhile, only their own character stands. Owns: opening and closing that screen, and who has the mouse.

const LAYER := 5

var screen: StoreScreen
var _dark := ColorRect.new()

var _walker: ThirdPersonWalker
var _traversal: Traversal
var _loadout: Loadout
var _spot: StoreSpot
var _hint := Label.new()


## For this player's character.
func _init(walker: ThirdPersonWalker, traversal: Traversal, loadout: Loadout) -> void:
	layer = LAYER
	_walker = walker
	_traversal = traversal
	_loadout = loadout


## Listens while it is there.
func _enter_tree() -> void:
	EventBus.subscribe(StoreReached, _on_reached)


## Lets go of everything.
func _exit_tree() -> void:
	EventBus.unsubscribe(StoreReached, _on_reached)
	close()


## The line at the bottom, and the key: Use, as for anything else.
func _ready() -> void:
	_dark.color = Color(0.0, 0.0, 0.0, 0.6)  # as behind the toolkit's menus
	_dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dark.hide()
	add_child(_dark)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 90)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.add_theme_font_size_override(&"font_size", 22)
	_hint.add_theme_constant_override(&"outline_size", 8)
	_hint.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_hint.hide()
	add_child(_hint)
	_walker.input.use.just_triggered.connect(open)


## Shows what the store has that the player stands in. Not on wheels, and not in the air.
func open() -> void:
	if _spot == null or screen != null or not _walker.can_process() or not _walker.grounded or _traversal.current != null:
		return
	screen = StoreScreen.new(_spot.store, _loadout)
	screen.done.pressed.connect(close)
	add_child(screen)
	_dark.show()
	_hint.hide()
	_walker.process_mode = Node.PROCESS_MODE_DISABLED
	InterfaceStack.open(close)
	MouseCapture.release()


## Back to the street.
func close() -> void:
	if screen == null:
		return
	screen.queue_free()
	screen = null
	_dark.hide()
	InterfaceStack.close(close)
	_walker.process_mode = Node.PROCESS_MODE_INHERIT
	_hint.visible = _spot != null
	if is_inside_tree():
		MouseCapture.capture()


## The player's own character came or left.
func _on_reached(event: StoreReached) -> void:
	if event.who != _walker:
		return
	if event.is_here:
		_spot = event.spot
		_hint.text = "%s: press E" % StoreScreen.TITLES[_spot.store]  # Clinic: press E
	elif _spot == event.spot:
		_spot = null
	_hint.visible = _spot != null and screen == null
