class_name PaintEyesLooked
extends RefCounted
## EventBus: the player looks out of a tag now, or stopped, or there was none to look out of.

const STOPPED := 0
const NOTHING_NEAR := -1

var which: int  ## 1 for the nearest tag, or one of the two above
var count: int
var metres: float  ## from the body
var colour: Color


## What happened.
func _init(p_which: int, p_count: int, p_metres := 0.0, p_colour := Color.WHITE) -> void:
	which = p_which
	count = p_count
	metres = p_metres
	colour = p_colour
