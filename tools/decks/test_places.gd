extends SceneTree
## Goes from the city to the Decks and back by the Esc menu's own buttons, and says whether one can play each time:
##
##   godot --headless --script res://tools/decks/test_places.gd -- online=false
##
## Ends with code 0 when it worked.

const LIMIT := 120.0  ## seconds until it counts as stuck

var _left: Array[String] = ["res://scenes/city.tscn", "res://scenes/decks.tscn", "res://scenes/city.tscn"]
var _seconds := 0.0


## Starts in the city.
func _initialize() -> void:
	change_scene_to_file(_left[0])


## Waits for each place to be ready, then opens the menu there and presses its button.
func _process(delta: float) -> bool:
	_seconds += delta
	if _seconds > LIMIT:
		print("FAILED: stuck before %s" % _left[0])  # FAILED: stuck before res://scenes/decks.tscn
		quit(1)
		return true
	if current_scene == null or current_scene.scene_file_path != _left[0] or paused:
		return false
	var play := current_scene.get_node(^"Play")
	if not play.is_physics_processing():
		return false
	print("ok: in %s" % _left[0])  # ok: in res://scenes/decks.tscn
	_left.pop_front()
	if _left.is_empty():
		quit(0)
		return true
	play._menu.router.open_menu()
	for button: Button in play._menu.find_children("*", "Button", true, false):
		if button.text.begins_with("Go to "):
			button.pressed.emit()
	return false
