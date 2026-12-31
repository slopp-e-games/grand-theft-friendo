class_name StoreScreen
extends PanelContainer
## What a store has, and the player's slots beside it: a button to fit each thing or take it out. It shows the
## `Loadout` and asks for changes with `FitRequested`; it changes nothing itself.

const TITLES: Dictionary[StringName, String] = {&"clinic": "Clinic", &"gear": "Gear shop"}
const WIDE := 940.0

var done := Button.new()

var _store := &""
var _loadout: Loadout
var _rows: Dictionary[StringName, Button] = {}
var _notes: Dictionary[StringName, Label] = {}
var _slots: SlotList


## Of this store.
func _init(store: StringName, loadout: Loadout) -> void:
	_store = store
	_loadout = loadout


## Follows the loadout while it is there.
func _enter_tree() -> void:
	EventBus.subscribe(LoadoutChanged, _on_changed)


## Stops.
func _exit_tree() -> void:
	EventBus.unsubscribe(LoadoutChanged, _on_changed)


## The title, the goods on the left, the slots on the right.
func _ready() -> void:
	custom_minimum_size.x = WIDE
	set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var edge := MarginContainer.new()
	for side: StringName in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
		edge.add_theme_constant_override(side, 22)
	add_child(edge)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 14)
	edge.add_child(column)
	var title := Label.new()
	title.text = "%s, everything free" % TITLES[_store]  # Clinic, everything free
	title.add_theme_font_size_override(&"font_size", 28)
	column.add_child(title)
	var halves := HBoxContainer.new()
	halves.add_theme_constant_override(&"separation", 34)
	column.add_child(halves)
	var goods := VBoxContainer.new()
	goods.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	goods.add_theme_constant_override(&"separation", 18)
	halves.add_child(goods)
	for fitting in Fitting.all():
		if fitting.store == _store:
			goods.add_child(_row(fitting))
	_slots = SlotList.new(_loadout)
	halves.add_child(_slots)
	done.text = "Done"
	done.size_flags_horizontal = Control.SIZE_SHRINK_END
	column.add_child(done)
	_refresh()
	(_rows.values()[0] as Button).grab_focus()


## One thing: what it gives, what it costs, its key, and the button.
func _row(fitting: Fitting) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 16)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override(&"separation", 2)
	row.add_child(words)
	_line(words, fitting.shown).add_theme_font_size_override(&"font_size", 20)
	_line(words, fitting.gives)
	_line(words, fitting.costs).theme_type_variation = UiBaseTheme.NOTE
	_line(words, fitting.how).theme_type_variation = UiBaseTheme.NOTE
	_notes[fitting.id] = _line(words, "")
	_notes[fitting.id].theme_type_variation = UiBaseTheme.NOTE
	var button := Button.new()
	button.custom_minimum_size = Vector2(120, 40)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(_on_pressed.bind(fitting.id))
	row.add_child(button)
	_rows[fitting.id] = button
	return row


## A line of words that breaks where it must.
static func _line(into: Control, words: String) -> Label:
	var line := Label.new()
	line.text = words
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	into.add_child(line)
	return line


## In or out.
func _on_pressed(id: StringName) -> void:
	var is_in := _loadout.is_fitted(id) and not _loadout.everything
	EventBus.emit(FitRequested.new(FitRequested.Want.TAKE_OUT if is_in else FitRequested.Want.FIT, id))


## What each button does now, and what it would push out.
func _refresh() -> void:
	for id in _rows:
		var is_in := _loadout.is_fitted(id) and not _loadout.everything
		_rows[id].text = "Take out" if is_in else "Fit"
		var out := _loadout.in_the_way_of(Fitting.of(id))
		_notes[id].text = "" if is_in or out.is_empty() else "Takes the place of %s." % " and ".join(out)  # Takes the place of Parachute and Loft.
		_notes[id].visible = _notes[id].text != ""


## The loadout is different.
func _on_changed(event: LoadoutChanged) -> void:
	if event.loadout == _loadout:
		_refresh()
