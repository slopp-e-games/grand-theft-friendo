class_name SkateTricks
extends RefCounted
## The tricks in the air, picked by the stick. Owns: how long each takes and what it pays: the bigger, the longer
## there is nothing to do but hope that it is done before the ground is.


## One trick.
class Trick:
	extends RefCounted
	var id: StringName
	## Seconds from start to done.
	var seconds: float
	## Metres a second it adds when done.
	var pays: float
	## Whole turns of the body: about up (a spin), about the way across (a flip) and about the way ahead (a roll).
	var turns: Vector3

	## A trick called `p_id`.
	func _init(p_id: StringName, p_seconds: float, p_pays: float, p_turns: Vector3) -> void:
		id = p_id
		seconds = p_seconds
		pays = p_pays
		turns = p_turns


static var GRAB := Trick.new(&"grab", 0.4, 0.8, Vector3.ZERO)
static var SPIN_LEFT := Trick.new(&"spin_left", 0.55, 1.4, Vector3(1.0, 0.0, 0.0))
static var SPIN_RIGHT := Trick.new(&"spin_right", 0.55, 1.4, Vector3(-1.0, 0.0, 0.0))
static var FRONT_FLIP := Trick.new(&"front_flip", 0.7, 2.0, Vector3(0.0, 1.0, 0.0))
static var BACK_FLIP := Trick.new(&"back_flip", 0.7, 2.0, Vector3(0.0, -1.0, 0.0))

## This much of a trick is enough to land on.
const NEARLY := 0.85


## The trick for the way the stick points, x to the right and y ahead, against the way of going.
static func pick(stick: Vector2) -> Trick:
	if stick.length() < 0.4:
		return GRAB
	if absf(stick.x) > absf(stick.y):
		return SPIN_RIGHT if stick.x > 0.0 else SPIN_LEFT
	return FRONT_FLIP if stick.y > 0.0 else BACK_FLIP


## The trick of that name, or null.
static func named(id: StringName) -> Trick:
	for trick: Trick in [GRAB, SPIN_LEFT, SPIN_RIGHT, FRONT_FLIP, BACK_FLIP]:
		if trick.id == id:
			return trick
	return null
