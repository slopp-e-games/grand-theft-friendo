class_name LoadoutChanged
extends RefCounted
## EventBus: what a player has fitted is different now.

var loadout: Loadout


## Whose.
func _init(p_loadout: Loadout) -> void:
	loadout = p_loadout
