class_name DecksMaterials
extends RefCounted
## Every surface of the Decks by name. Owns: which shader each has. What is brick, asphalt or concrete here is a
## name and a tint, so that better surfaces can take their place in this one file.

const SHADERS := "res://scripts/decks/shaders/"
const GLASS := TrafficCars.MATERIAL_SET + "glass.tres"

var _made: Dictionary[StringName, ShaderMaterial] = {}
var _noise := NoiseTexture2D.new()
var _signs := SignSheet.new()


## Starts on the two pictures everything uses: the noise and the sheet of signs.
func _init() -> void:
	var source := FastNoiseLite.new()
	source.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	source.frequency = 0.012
	source.fractal_octaves = 5
	source.fractal_gain = 0.55
	source.seed = 4
	_noise.width = 512
	_noise.height = 512
	_noise.seamless = true
	_noise.generate_mipmaps = true
	_noise.noise = source
	_signs.draw(_on_signs_drawn)


## The material called `material`: facade, wet, concrete, metal, cloth, light or sign.
func of(material: StringName) -> ShaderMaterial:
	if _made.has(material):
		return _made[material]
	var made := ShaderMaterial.new()
	made.resource_name = material
	match material:
		&"facade":
			made.shader = load(SHADERS + "facade.gdshader")
			FacadeAtlas.apply(made)
		&"wet":
			made.shader = load(SHADERS + "wet_ground.gdshader")
		&"light":
			made.shader = load(SHADERS + "light.gdshader")
		&"sign":
			made.shader = load(SHADERS + "sign.gdshader")
		_:
			made.shader = load(SHADERS + "stained.gdshader")
			made.set_shader_parameter(&"metal", 0.75 if material == &"metal" else 0.0)
	made.set_shader_parameter(&"noise_map", _noise)
	_made[material] = made
	return made


## Gives a car's windows this night to mirror: the lit city low down, a dark sky above it. All cars
## elsewhere keep theirs, so it is a copy and not `TrafficCars.set_sky`.
func dim_glass(mesh: MeshInstance3D) -> void:
	for surface in mesh.mesh.get_surface_count():
		var day := mesh.get_surface_override_material(surface)
		if day == null or day.resource_path != GLASS:
			continue
		if not _made.has(&"glass"):
			var night: ShaderMaterial = day.duplicate()
			night.set_shader_parameter(&"sky_zenith", Color(0.09, 0.1, 0.12))
			night.set_shader_parameter(&"sky_horizon", Color(0.5, 0.36, 0.27))
			night.set_shader_parameter(&"ground_horizon", Color(0.2, 0.15, 0.13))
			night.set_shader_parameter(&"ground_bottom", Color(0.03, 0.03, 0.035))
			night.set_shader_parameter(&"sun_intensity", 0.0)
			_made[&"glass"] = night
		mesh.set_surface_override_material(surface, _made[&"glass"])


## The noise picture, for a shader of somebody else's.
func noise() -> Texture2D:
	return _noise


## The sheet is ready: every sign shows its own.
func _on_signs_drawn(sheet: ImageTexture) -> void:
	of(&"sign").set_shader_parameter(&"sheet", sheet)
