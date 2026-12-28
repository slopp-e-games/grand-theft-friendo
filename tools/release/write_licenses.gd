extends SceneTree
## Writes Godot's license and its third-party notices, which a shipped build owes, to the path after `--`.


func _init() -> void:
	var file := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	file.store_line("Godot Engine\n\n" + Engine.get_license_text())
	for part: Dictionary in Engine.get_copyright_info():
		file.store_line("\n%s" % part["name"])
		for piece: Dictionary in part["parts"]:
			file.store_line("  (c) %s\n  License: %s" % ["\n  (c) ".join(piece["copyright"]), piece["license"]])
	var texts := Engine.get_license_info()
	for name: String in texts:
		file.store_line("\n---- %s ----\n\n%s" % [name, texts[name]])
	quit()
