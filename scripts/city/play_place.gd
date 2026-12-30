class_name PlayPlace
extends Node3D
## A place that somebody can walk around in: what `CityPlay` has to know about where it is. A scene's root extends
## this, and raises `finished` once, when the ground can be stood on.

@warning_ignore("unused_signal")  # its children raise it
signal finished


## Names this place on the network: only players in the same one meet.
func place_name() -> String:
	return ""


## A number that differs when what is built here does, for a test of two computers.
func fingerprint() -> int:
	return 0


## Everything a player can reach.
func bounds() -> AABB:
	return AABB()


## How high the ground is there, the lowest of them where there are several.
func ground_at(_spot: Vector2) -> float:
	return 0.0


## Where a new player may stand, the best first.
func start_spots() -> Array[Vector3]:
	return []


## Puts the trash cans where they belong.
func put_out(_cans: TrashCans) -> void:
	pass


## The world's clock was set, in seconds: what moves by it goes where it is at that time on every computer.
func set_clock(_seconds: float) -> void:
	pass
