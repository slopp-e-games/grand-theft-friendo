extends "res://addons/edub_toolkit/sh/record_scenario.gd"
## What `film.py` films: player two's view of the game, with a line that says what his world holds just now.

var _play: CityPlay
var _line := Label.new()


## The game with a scripted character.
func scene() -> String:
	return "res://tools/together/play.tscn"


## The city stands and the character is on the street.
func is_ready(root: Node) -> bool:
	_play = root.get_node(^"City/Play")
	return _play.is_physics_processing()


## Adds the line under the game's own, and leaves out what a computer without a graphics card can't afford.
func begin() -> void:
	var view := _play.get_viewport()
	view.msaa_3d = Viewport.MSAA_DISABLED
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	if OS.has_environment("FILM_SHARPNESS"):
		view.scaling_3d_scale = OS.get_environment("FILM_SHARPNESS").to_float()
	view.world_3d.environment.ssao_enabled = false
	var layer := CanvasLayer.new()
	_play.add_child(layer)
	_line.position = Vector2(16.0, 48.0)
	_line.add_theme_font_size_override(&"font_size", 28)
	_play._here.add_theme_font_size_override(&"font_size", 28)
	_line.add_theme_constant_override(&"outline_size", 6)
	_line.add_theme_color_override(&"font_outline_color", Color.BLACK)
	layer.add_child(_line)
	step(0.0)


## Keeps the line true: it is read from the shared state, not from the script.
func step(_delta: float) -> void:
	var cans := _play.changes.keys().filter(func(key: int) -> bool: return key < 0xFFFFFFFF).size()
	_line.text = "Bo's world: %s, %s" % [_count(_play.paint.stamps().size(), "spray mark"), _count(cans, "moved can")]  # Bo's world: 1 spray mark, 0 moved cans


## The script says when it is over.
func is_done() -> bool:
	return _play.get_parent().get_parent().is_over


## "no cans", "1 can", "2 cans".
static func _count(number: int, what: String) -> String:
	return "%s %s%s" % ["no" if number == 0 else str(number), what, "" if number == 1 else "s"]  # no moved cans
