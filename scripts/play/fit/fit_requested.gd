class_name FitRequested
extends RefCounted
## EventBus: the player wants something in or out, or everything at once. Buttons raise it, `Loadout` acts on it.

enum Want { FIT, TAKE_OUT, EVERYTHING, OWN_SET }

var want: Want
var id: StringName  ## of the fitting, for the first two


## What is wanted.
func _init(p_want: Want, p_id := &"") -> void:
	want = p_want
	id = p_id
