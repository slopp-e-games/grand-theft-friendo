class_name SlotList
extends VBoxContainer
## The player's slots and what fills them, with the switch for having everything at once. The stores show it, and the
## Esc menu.

const NAMES: Dictionary[StringName, String] = {&"head": "Head", &"arms": "Arms", &"body": "Body", &"legs": "Legs",
	&"back": "Back", &"hand": "Hand", &"feet": "Feet"}

var _loadout: Loadout
var _lines: Dictionary[StringName, Label] = {}
var _all := CheckButton.new()
var _note := Label.new()


## Of this player.
func _init(loadout: Loadout) -> void:
	_loadout = loadout
	custom_minimum_size.x = 300.0


## Follows the loadout while it is there.
func _enter_tree() -> void:
	EventBus.subscribe(LoadoutChanged, _on_changed)


## Stops.
func _exit_tree() -> void:
	EventBus.unsubscribe(LoadoutChanged, _on_changed)


## A line for each slot, the switch, and what it means.
func _ready() -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 18)
	add_child(grid)
	for slot in Fitting.SLOTS:
		var name_of := Label.new()
		name_of.text = NAMES[slot]
		name_of.theme_type_variation = UiBaseTheme.NOTE
		grid.add_child(name_of)
		_lines[slot] = Label.new()
		grid.add_child(_lines[slot])
	_all.text = "Everything at once"
	_all.toggled.connect(_on_toggled)
	add_child(_all)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.theme_type_variation = UiBaseTheme.NOTE
	add_child(_note)
	_refresh()


## What is where now.
func _refresh() -> void:
	for slot in _lines:
		var there := _loadout.in_slot(slot)
		var text := there.shown if there != null else "empty"
		if slot == &"feet":
			text = "skates and board, for everyone"
		elif _loadout.everything:
			text = "everything"
		_lines[slot].text = text
	_all.set_pressed_no_signal(_loadout.everything)
	_note.text = "Every move works, without slots. Fitting something starts a set of your own." if _loadout.everything else "Only what is in your slots works. The clinic and the gear shop on the Decks swap it."


## The switch.
func _on_toggled(on: bool) -> void:
	EventBus.emit(FitRequested.new(FitRequested.Want.EVERYTHING if on else FitRequested.Want.OWN_SET))


## The loadout is different.
func _on_changed(event: LoadoutChanged) -> void:
	if event.loadout == _loadout:
		_refresh()
