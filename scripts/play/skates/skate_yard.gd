class_name SkateYard
extends Node3D
## A practice yard for the street skates: one loop of everything they do, from a kicker up over rails and a wall to
## a deck, and by a cable or a ramp back down to where it began. Gray on purpose, the rails in color. Owns: what is
## in it and where. The measures are what `what a level needs` asks for.

const FLOOR := Color(0.23, 0.24, 0.27)
const CONCRETE := Color(0.62, 0.62, 0.66)
const DARK := Color(0.4, 0.42, 0.5)
const PINK := Color(0.95, 0.2, 0.5)
const CYAN := Color(0.1, 0.8, 0.9)
const YELLOW := Color(1.0, 0.75, 0.1)
## The deck's height.
const DECK := 5.0
## Where the loop starts, looking along -Z.
const START := Vector3(0, 0, 24)


## Builds it all.
func _init() -> void:
	_ground()
	_first_rails()
	_north_wall()
	_deck()
	_way_down()
	_plaza()


## The floor, and walls round it.
func _ground() -> void:
	solid(Vector3(110, 1, 100), Vector3(20, -0.5, -10), FLOOR)
	for wall: Array in [[Vector3(110, 9, 1), Vector3(20, 4.5, 40.5)], [Vector3(1, 9, 100), Vector3(-35.5, 4.5, -10)],
			[Vector3(1, 14, 100), Vector3(75.5, 7, -10)]]:
		solid(wall[0], wall[1], CONCRETE)


## A kicker, a rail up from it, and a bent one that carries on.
func _first_rails() -> void:
	ramp(Vector3(0, 0, 13), Vector3(0, 1.5, 8.5), 4.0)
	rail([Vector3(0, 1.5, 4), Vector3(0, 1.8, -18)], PINK)
	var bend: Array[Vector3] = []
	for i in 13:
		var turn := deg_to_rad(i * 7.5)
		bend.append(Vector3(20.0 - 20.0 * cos(turn), 2.0 + i * 0.09, -24.0 - 20.0 * sin(turn)))
	bend.append(Vector3(27, 3.2, -44))
	rail(bend, PINK)


## The wall beyond the bent rail's end, with trim to ride over, and a rail to kick off to.
func _north_wall() -> void:
	solid(Vector3(110, 14, 1), Vector3(20, 7, -46.9), CONCRETE)
	for i in 14:
		solid(Vector3(0.3, 14, 0.12), Vector3(-30.0 + i * 8.0, 7, -46.35), DARK)
	rail([Vector3(36, 4.6, -41.5), Vector3(47, 5.6, -41.5)], CYAN)


## The upper level, with an edge to grind.
func _deck() -> void:
	solid(Vector3(22, 0.6, 52), Vector3(59, DECK - 0.3, -14), DARK)
	for z: float in [-36.0, -20.0, -4.0, 8.0]:
		solid(Vector3(1.2, DECK - 0.6, 1.2), Vector3(52, (DECK - 0.6) * 0.5, z), CONCRETE)
	rail([Vector3(48.0, DECK + 0.05, -38), Vector3(48.0, DECK + 0.05, 10)], YELLOW, 0.05)
	solid(Vector3(12, 4, 9), Vector3(64, DECK + 2, -16), CONCRETE)
	solid(Vector3(3, 1, 0.5), Vector3(56, DECK + 0.5, -24), CONCRETE)
	rail([Vector3(54.5, DECK + 1.02, -24.0), Vector3(54.5, DECK + 1.02, -24.0) + Vector3(3, 0, 0)], YELLOW, 0.0)


## From the deck back to the start: a cable for those who jump to it, and a ramp for everybody.
func _way_down() -> void:
	var cable: Array[Vector3] = []
	for i in 25:
		cable.append(Vector3(47.5, DECK + 0.5, 17).bezier_interpolate(Vector3(47, DECK - 0.4, 31), Vector3(30, 3.0, 34), Vector3(5, 1.3, 32), i / 24.0))
	rail(cable, CYAN, 0.045)
	solid(Vector3(0.25, DECK + 0.4, 0.25), Vector3(47.5, (DECK + 0.4) * 0.5, 16.8), DARK)
	solid(Vector3(0.25, 1.2, 0.25), Vector3(4.9, 0.6, 32), DARK)
	ramp(Vector3(62, 0, 29), Vector3(62, DECK, 12), 7.0)
	rail([Vector3(58.4, DECK + 0.95, 11.5), Vector3(58.4, 0.95, 28.5)], YELLOW)


## Rails side by side to hop across, and a long low wall.
func _plaza() -> void:
	for i in 4:
		rail([Vector3(12 + i * 4.0, 0.9, 6), Vector3(12 + i * 4.0, 0.9, -14)], [PINK, CYAN, YELLOW, CYAN][i])
	solid(Vector3(0.6, 3.5, 26), Vector3(-10, 1.75, -8), CONCRETE)
	rail([Vector3(-10, 3.55, 5), Vector3(-10, 3.55, -21)], CYAN, 0.05)


## Something solid of this size, its middle at `at`.
func solid(size: Vector3, at: Vector3, colour: Color, turned := Vector3.ZERO) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var drawn := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	drawn.mesh = mesh
	var paint := ShaderMaterial.new()
	paint.shader = preload("skate_yard.gdshader")
	paint.set_shader_parameter(&"colour", colour)
	paint.set_shader_parameter(&"lines", colour.lightened(0.35))
	drawn.material_override = paint
	body.add_child(drawn)
	body.position = at
	body.rotation = turned
	add_child(body)


## A slope of this width from `low` to `high`, both the middle of its top's edges.
func ramp(low: Vector3, high: Vector3, wide: float) -> void:
	var along := high - low
	var way := Basis.looking_at(along.normalized())
	solid(Vector3(wide, 0.4, along.length()), (low + high) * 0.5 - way.y * 0.2, DARK, way.get_euler())


## A rail through these points.
func rail(points: Array[Vector3], colour: Color, tube := 0.06) -> void:
	add_child(RailLine.through(PackedVector3Array(points), tube, colour))
	if tube <= 0.0 or points[0].y > 3.0 or points.size() > 2:
		return
	for share: float in [0.02, 0.35, 0.65, 0.98]:
		var top := points[0].lerp(points[-1], share)
		solid(Vector3(0.06, top.y - 0.08, 0.06), Vector3(top.x, (top.y - 0.08) * 0.5, top.z), DARK)
