class_name SkateTrickKey
extends TraversalMove
## The key for tricks on the `StreetSkates`. It never has the body itself: it is in the list so that its key stands in
## the Controls tab beside the others.


## Its name, number and key.
func _init() -> void:
	id = &"skate_trick"
	number = 13
	shown = "Trick on the skates (in the air)"
	keys = [InputMappingBuilder.key(KEY_E), InputMappingBuilder.pad_axis(JOY_AXIS_TRIGGER_RIGHT)]


## Hands it to the skates in use.
func pressed() -> void:
	var skates := traversal.current as StreetSkates
	if skates != null:
		skates.trick()
