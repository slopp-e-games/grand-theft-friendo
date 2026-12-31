class_name StoreReached
extends RefCounted
## EventBus: a character came to where a store serves, or left it.

var spot: StoreSpot
var who: Node3D
var is_here: bool


## Who, where, and whether they came.
func _init(p_spot: StoreSpot, p_who: Node3D, p_is_here: bool) -> void:
	spot = p_spot
	who = p_who
	is_here = p_is_here
