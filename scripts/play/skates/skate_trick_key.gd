class_name SkateTrickKey
extends TraversalMove
## The key for a trick on the `StreetSkates`, and for the slam of the `HoverBoard`. It never has the body itself: it is in the list so that its key stands in
## the Controls tab beside the others.


## Its name, number and key.
func _init() -> void:
	id = &"skate_trick"
	number = 13
	shown = "In the air: trick on the skates, slam on the board"
	keys = [InputMappingBuilder.key(KEY_E), InputMappingBuilder.pad_axis(JOY_AXIS_TRIGGER_RIGHT)]


## Hands it to what is ridden.
func pressed() -> void:
	var ride := traversal.current as StreetRide
	if ride != null:
		ride.trick()
