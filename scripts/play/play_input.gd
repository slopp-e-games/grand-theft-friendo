class_name PlayInput
extends RefCounted
## The game's own keys, beside the toolkit's on-foot ones (`ThirdPersonInputDefaults`). Both can be changed in the
## Esc menu's Input tab.
##
## | Action | Keyboard | Gamepad | Does |
## |---|---|---|---|
## | spray       | F | B | stamps paint on the wall in front of the character |
## | kick        | C | D-pad up | kicks the loose thing in front of the character |
## | change_view | V |   | from the character to the flying camera and back |

const CONTEXT := &"friendo_play"

var spray := InputActionFactory.make("spray", GUIDEAction.GUIDEActionValueType.BOOL, false, "Spray paint")
var kick := InputActionFactory.make("kick", GUIDEAction.GUIDEActionValueType.BOOL, false, "Kick")
var change_view := InputActionFactory.make("change_view", GUIDEAction.GUIDEActionValueType.BOOL, false, "Fly over the city / walk")

var _context := GUIDEMappingContext.new()


## Binds the keys; nothing listens until `enable`.
func _init() -> void:
	var b := InputMappingBuilder
	_context.display_name = "In the city"
	_context.mappings = [
		b.mapping(spray, [b.pressed(b.key(KEY_F)), b.pressed(b.pad_button(JOY_BUTTON_B))]),
		b.mapping(kick, [b.pressed(b.key(KEY_C)), b.pressed(b.pad_button(JOY_BUTTON_DPAD_UP))]),
		b.mapping(change_view, [b.pressed(b.key(KEY_V))]),
	]


## Starts listening, with the player's own keys if they changed any.
func enable() -> void:
	InputContexts.register(CONTEXT, _context)
	GUIDE.enable_mapping_context(_context)


## Stops listening.
func disable() -> void:
	GUIDE.disable_mapping_context(_context)
