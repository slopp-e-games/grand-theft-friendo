class_name DeckRoad
extends RefCounted
## A road in the air along a line: its top, its underside, walls at the edges with a line of light on them, and lane
## marks, all solid. Banked roads aren't here yet. Owns: the cross-section.

const THICK := 1.1
const WALL_HIGH := 1.0
const WALL_THICK := 0.3

var width := 8.0
var thick := THICK
var glow := DecksPlan.AMBER
var glow_strength := 0.35
var lanes := 1
## Whether the wall is left out: `func(point of the line, right side) -> bool`.
var is_open := func(_index: int, _right: bool) -> bool: return false


## Builds the road along `line` into `mesher`.
func build(mesher: BlockMesher, line: PackedVector3Array) -> void:
	var sides := PackedVector3Array()
	for i in line.size():
		sides.append(right_of(line, i))
	var up := Vector3.UP
	var along := 0.0
	for i in line.size() - 1:
		var a := line[i]
		var b := line[i + 1]
		var a_left := a - sides[i] * width / 2.0
		var a_right := a + sides[i] * width / 2.0
		var b_left := b - sides[i + 1] * width / 2.0
		var b_right := b + sides[i + 1] * width / 2.0
		var length := a.distance_to(b)
		var drop := Vector3.DOWN * thick
		mesher.quad(a_left, a_right, b_right, b_left, &"wet", Color(0.085, 0.088, 0.095, 0.66))
		mesher.solid_quad(a_left, a_right, b_right, b_left)
		mesher.solid_quad(a_left + drop, a_right + drop, b_right + drop, b_left + drop)
		mesher.quad(b_left + drop, b_right + drop, a_right + drop, a_left + drop, &"concrete", StreetKit.CONCRETE, Vector2.ZERO, Rect2(0, along, width, length))
		for right: bool in [false, true]:
			var from := a_right if right else a_left
			var to := b_right if right else b_left
			var inward_a := -sides[i] if right else sides[i]
			var inward_b := -sides[i + 1] if right else sides[i + 1]
			var open: bool = is_open.call(i, right)
			var high := up * (0.0 if open else WALL_HIGH)
			_face(mesher, from + drop, to + drop, to + high, from + high, right, &"concrete", StreetKit.CONCRETE)
			var out_a := -inward_a * 0.03
			var out_b := -inward_b * 0.03
			_face(mesher, from + out_a - up * 0.35, to + out_b - up * 0.35, to + out_b - up * 0.1, from + out_a - up * 0.1, right, &"light", Color(glow, glow_strength))
			if open:
				continue
			var in_from := from + inward_a * WALL_THICK
			var in_to := to + inward_b * WALL_THICK
			_face(mesher, in_from, in_to, in_to + high, in_from + high, not right, &"concrete", StreetKit.CONCRETE)
			_face(mesher, in_from + inward_a * 0.02 + up * 0.72, in_to + inward_b * 0.02 + up * 0.72, in_to + inward_b * 0.02 + up * 0.8, in_from + inward_a * 0.02 + up * 0.8, not right, &"light", Color(glow, glow_strength * 0.55))
			if right:
				mesher.quad(in_from + high, from + high, to + high, in_to + high, &"concrete", StreetKit.CONCRETE)
			else:
				mesher.quad(from + high, in_from + high, in_to + high, to + high, &"concrete", StreetKit.CONCRETE)
			mesher.solid_quad(in_from, in_to, in_to + high, in_from + high)
			mesher.solid_quad(from, to, to + high, from + high)
			mesher.solid_quad(from + high, to + high, in_to + high, in_from + high)
		_mark(mesher, a, b, sides[i], sides[i + 1], along, length)
		along += length


## Which way is right of the line at a point, level.
static func right_of(line: PackedVector3Array, index: int) -> Vector3:
	var way := line[mini(index + 1, line.size() - 1)] - line[maxi(index - 1, 0)]
	return Vector3(way.x, 0.0, way.z).normalized().cross(Vector3.UP)


## `line` moved `metres` to its right.
static func beside(line: PackedVector3Array, metres: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in line.size():
		out.append(line[i] + right_of(line, i) * metres)
	return out


## Lane lines: dashes between lanes one way, a double line in the middle.
func _mark(mesher: BlockMesher, a: Vector3, b: Vector3, side_a: Vector3, side_b: Vector3, along: float, length: float) -> void:
	var up := Vector3.UP * 0.012
	for k in range(1, lanes):
		var part := (float(k) / lanes - 0.5) * (width - 1.2)
		var middle := lanes % 2 == 0 and k * 2 == lanes
		for off: float in ([-0.18, 0.18] if middle else [0.0]):
			var at_a := a + side_a * (part + off) + up
			var at_b := b + side_b * (part + off) + up
			var from := 0.0
			while from < length:
				# solid in the middle; elsewhere three metres of line in every nine
				var dash := fposmod(along + from, 9.0)
				var step := minf(length - from, (3.0 - dash) if dash < 3.0 else (9.0 - dash))
				if middle or dash < 3.0:
					var low := at_a.lerp(at_b, from / length)
					var high := at_a.lerp(at_b, (from + step) / length)
					var wide := side_a * 0.07
					mesher.quad(low - wide, low + wide, high + wide, high - wide, &"paint", Color(0.9, 0.6, 0.16, 0.7) if middle else Color(0.8, 0.8, 0.76, 0.7))
				from += maxf(step, 0.05)


## A face of the road's side: seen from the right when `right`.
func _face(mesher: BlockMesher, a: Vector3, b: Vector3, c: Vector3, d: Vector3, right: bool, material: StringName, tint: Color) -> void:
	var size := Rect2(0, 0, a.distance_to(b), a.distance_to(d))
	if right:
		mesher.quad(a, b, c, d, material, tint, Vector2.ZERO, size)
	else:
		mesher.quad(b, a, d, c, material, tint, Vector2.ZERO, size)
