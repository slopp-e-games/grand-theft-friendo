class_name Fitting
extends RefCounted
## One thing a store has: an augment or a piece of gear, a row of `fittings.json`. A new one is a new row, and the
## moves it switches on are moves of `Ways`.

## The places something goes, from head to foot: four in the body for augments, three on it for gear.
const SLOTS: Array[StringName] = [&"head", &"arms", &"body", &"legs", &"back", &"hand", &"feet"]
const FILE := "res://scripts/play/fit/fittings.json"

static var _all: Array[Fitting] = []

var id := &""
var shown := ""
var store := &""  ## `clinic` or `gear`
var slots: Array[StringName] = []  ## everything it fills
var moves: Array[StringName] = []  ## what it lets the player do, by the ids of the moves
var gives := ""
var costs := ""
var how := ""  ## the keys, as they are until the player changes them


## Every one there is, in the order the stores show them.
static func all() -> Array[Fitting]:
	if _all.is_empty():
		for row: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(FILE)):
			var made := Fitting.new()
			made.id = StringName(row["id"])
			made.shown = row["name"]
			made.store = StringName(row["store"])
			made.slots.assign(row["slots"].map(func(slot: String) -> StringName: return StringName(slot)))
			made.moves.assign(row["moves"].map(func(move: String) -> StringName: return StringName(move)))
			made.gives = row["gives"]
			made.costs = row["costs"]
			made.how = row["how"]
			_all.append(made)
	return _all


## The one with this id, or null.
static func of(wanted: StringName) -> Fitting:
	for fitting in all():
		if fitting.id == wanted:
			return fitting
	return null
