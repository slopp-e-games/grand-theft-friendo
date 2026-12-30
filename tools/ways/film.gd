extends "res://addons/edub_toolkit/sh/record_scenario.gd"
## One part of the film of the ways to get about (`film.py`): a scripted character, and a line that says which way it is
## and what its keys are.

var _play: CityPlay
var _args := KeyValueArgs.parse()


## The game with a scripted character, in the Decks.
func scene() -> String:
	return "res://tools/together/play_decks.tscn"


## The city stands and the character is in it.
func is_ready(root: Node) -> bool:
	_play = root.get_node(^"Decks/Play")
	return _play.is_physics_processing()


## Puts the words up, and leaves out what a computer without a graphics card can't afford.
func begin() -> void:
	var view := _play.get_viewport()
	view.msaa_3d = Viewport.MSAA_DISABLED
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	var air := (_play.get_node(^"../WorldEnvironment") as WorldEnvironment).environment
	air.ssao_enabled = false
	air.ssr_enabled = false
	air.volumetric_fog_enabled = OS.has_environment("FILM_HAZE")
	view.scaling_3d_scale = OS.get_environment("FILM_SHARPNESS").to_float() if OS.has_environment("FILM_SHARPNESS") else 1.0
	# It is night, and the film is about the character.
	var lamp := OmniLight3D.new()
	lamp.light_cull_mask = Looks.LAYER
	lamp.light_energy = 5.0
	lamp.omni_range = 14.0
	lamp.position = Vector3(1.5, 2.0, -1.0)
	_play.walker.camera.add_child(lamp)
	_play._here.hide()
	var layer := CanvasLayer.new()
	_play.add_child(layer)
	var words := Label.new()
	words.text = _args.get(&"words", "").replace("_", " ").replace("/", "\n")
	words.position = Vector2(20.0, 16.0)
	words.add_theme_font_size_override(&"font_size", roundi(view.get_visible_rect().size.y / 30.0))
	words.add_theme_constant_override(&"outline_size", 8)
	words.add_theme_color_override(&"font_outline_color", Color.BLACK)
	layer.add_child(words)


## The script says when it is over.
func is_done() -> bool:
	return _play.get_parent().get_parent().is_over
