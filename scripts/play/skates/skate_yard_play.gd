class_name SkateYardPlay
extends Node3D
## Somebody on street skates in the `SkateYard`, by themselves: the character, its ways to get about, paint, and the
## Esc menu. For trying the skates; the city has all of this in `CityPlay`.
## For one run, after `--`: `look=2` for which of the people to be, `colour=0` for the paint.

var world := OpenWorld.new()
var paint := SprayPaint.new(world, WorldChanges.new(world))
var walker := ThirdPersonWalker.new()
var traversal := Ways.of_getting_about()

var _args := KeyValueArgs.parse()
var _keys := PlayInput.new()
var _looks := Looks.new(traversal.moves())


## Puts them at the start, skates on.
func _ready() -> void:
	add_child(SkateYard.new())
	walker.mover = traversal
	add_child(walker)
	_looks.dress(walker.figure, int(KeyValueArgs.number(_args, &"look", 0)))
	add_child(paint)
	add_child(world)
	add_child(DefaultPauseMenu.new([]))
	_keys.spray.just_triggered.connect(spray)
	_keys.enable()
	traversal.enable()
	await get_tree().physics_frame
	walker.stand_at(SkateYard.START, 1.0)
	walker.face(Vector3.FORWARD)
	await get_tree().physics_frame
	while traversal.walker == null:
		await get_tree().physics_frame
	traversal.press(&"skates")


## Stops listening.
func _exit_tree() -> void:
	_looks.finish()
	_keys.disable()
	traversal.disable()


## As in the city.
func spray() -> bool:
	var colour := int(KeyValueArgs.number(_args, &"colour", 0))
	var skates := traversal.current as StreetSkates
	return skates.spray(paint, colour) if skates != null else paint.spray(walker, colour)
