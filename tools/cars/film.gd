extends "res://addons/edub_toolkit/sh/record_scenario.gd"
## Films the ten cars on the test street: along the parked row with each one's name, doors, then traffic.
##   bash addons/edub_toolkit/sh/record.sh tools/cars/film.gd --max-seconds 400 --out screenshots/cars
## Without a graphics card a second of film takes some 20 seconds. Nothing it makes is kept in git.

const ROLES := {"shard": "fast road", "skiff": "fast road, open top", "ledger": "the deck's executives", "bailiff": "police",
	"lantern": "taxi", "relic": "old town, patched up", "barrow": "three-wheeled courier", "crate": "deliveries and adverts",
	"ox": "freight, old streets only", "douser": "fire engine, on the Ox's chassis"}
const ROW := 14.0  ## seconds along the row
const DOORS := 7.0
const DRIVING := 8.0

var _street: CarStreet
var _camera: Camera3D
var _label: Label
var _opened := {}


## The place it films.
func scene() -> String:
	return "res://scenes/car_street.tscn"


## Takes the camera and puts up the name plate.
func begin() -> void:
	_street = world as CarStreet
	_camera = _street.get_node("Camera")
	_camera.set(&"enabled", false)
	_street.show_traffic(false)
	_camera.fov = 52.0
	var layer := CanvasLayer.new()
	_label = Label.new()
	_label.position = Vector2(48, 560)
	_label.add_theme_font_size_override(&"font_size", 34)
	_label.add_theme_constant_override(&"outline_size", 10)
	_label.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.8))
	layer.add_child(_label)
	_street.add_child(layer)


## The three parts, one after the other.
func step(_delta: float) -> void:
	var t := movie_seconds
	if t < ROW:
		_pass_the_row(t / ROW)
	elif t < ROW + DOORS:
		_show_doors(t - ROW)
	else:
		_watch_traffic(t - ROW - DOORS)


## After the last part.
func is_done() -> bool:
	return movie_seconds >= ROW + DOORS + DRIVING


## Along the parked cars, naming the one in the middle.
func _pass_the_row(share: float) -> void:
	var z := lerpf(31.5, -24.0, share)
	_camera.look_at_from_position(Vector3(lerpf(1.0, -1.6, share), lerpf(1.7, 2.6, share), z), Vector3(8.4, lerpf(0.9, 1.7, share), z - 3.2))
	var nearest := ""
	var best := INF
	for preset: String in _street.show_cars:
		var away := absf(_street.show_cars[preset].global_position.z - (z - 1.6))
		if away < best:
			best = away
			nearest = preset
	_name(nearest)


## The wedge's doors go up, the saloon's open away from each other.
func _show_doors(t: float) -> void:
	var preset := "shard" if t < DOORS / 2.0 else "ledger"
	var at: Vector3 = _street.show_cars[preset].global_position
	var turn := (t - (0.0 if preset == "shard" else DOORS / 2.0)) * 0.05
	if preset == "shard":
		_camera.look_at_from_position(at + Vector3(-4.8, 1.7, 2.6 - turn * 5.0), at + Vector3(0.0, 0.65, 0.0))
	else:
		_camera.look_at_from_position(at + Vector3(-4.6 + turn * 4.0, 2.2, 4.4), at + Vector3(0.2, 0.7, 0.0))
	if not _opened.has(preset):
		_opened[preset] = true
		_street.open(preset, 1.0, 1.8)
	_name(preset)


## From the kerb, cars coming by.
func _watch_traffic(t: float) -> void:
	if not _opened.has("traffic"):
		_opened["traffic"] = true
		_street.show_traffic(true)
		_camera.fov = 65.0
		_label.text = ""
	_camera.look_at_from_position(Vector3(-4.4, 1.25 + t * 0.12, 16.0 - t * 0.5), Vector3(0.9, 1.0, -8.0))


## What the plate says.
func _name(preset: String) -> void:
	_label.text = "%s: %s" % [preset.capitalize(), ROLES[preset]]  # Shard: fast road
