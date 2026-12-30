class_name Kick
extends RefCounted
## A kick at whatever loose thing is in front of the character. Owns: how far a foot reaches and how hard it is.
## The engine's physics does the rest.

const REACH := 1.0  ## metres in front of the character's middle
const WIDTH := 0.35
const SHIN := 0.45  ## metres over the ground
const SPEED := 4.2  ## metres a second that a light thing leaves with
const STRONGEST := 30.0  ## newton-seconds: heavier things go slower
const LIFT := 0.3  ## of the push, upward
const HIGH := 0.22  ## metres over a thing's middle that it is hit, so that it goes over


## Kicks the nearest loose thing that `walker` faces. False when there is none.
static func at_what_is_near(walker: ThirdPersonWalker) -> bool:
	var way := Vector3.FORWARD.rotated(Vector3.UP, walker.figure.facing)
	var foot := SphereShape3D.new()
	foot.radius = WIDTH
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = foot
	query.collision_mask = 1
	query.exclude = [walker.get_rid()]
	var best: RigidBody3D = null
	for share: float in [0.5, 1.0]:
		query.transform.origin = walker.global_position + Vector3.UP * SHIN + way * REACH * share
		for hit in walker.get_world_3d().direct_space_state.intersect_shape(query):
			var body := hit.collider as RigidBody3D
			if best == null and body != null and not body.freeze:
				best = body
	if best == null:
		return false
	var push := (way + Vector3.UP * LIFT) * minf(best.mass * SPEED, STRONGEST)
	best.apply_impulse(push, Vector3.UP * HIGH)
	EventBus.emit(WorldInteraction.new(WorldInteraction.HIT, best, best.global_position, 1.0, walker))
	return true
