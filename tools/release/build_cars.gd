extends SceneTree
## Builds the models in built_models.cfg on Linux, before anything opens the editor. The toolkit's builder does
## this itself when the editor starts, but hands its shell line to OS.execute in a way that only survives on
## Windows: on Linux the build waits forever. Same builder, same stamps, so the editor then finds them current.

const Builder := preload("res://addons/edub_toolkit/built_models/built_model_builder.gd")
const RECIPES := "res://built_models.cfg"


func _init() -> void:
	var builder := Builder.new()
	builder.run_script = _run_blender
	builder.build_stale()
	var recipes := ConfigFile.new()
	var missing := 1 if recipes.load(RECIPES) != OK else 0
	for model in recipes.get_sections():
		if not FileAccess.file_exists("res://%s.sources" % model):
			printerr("not built: ", model)
			missing += 1
	quit(1 if missing > 0 else 0)


func _run_blender(words: PackedStringArray) -> bool:
	# No output array: with one, Godot goes through a shell and loses the quoting.
	return OS.execute("bash", PackedStringArray(["addons/edub_toolkit/sh/blender.sh"]) + words) == 0
