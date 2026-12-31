class_name StoreSpot
extends Area3D
## Where a player stands to be served in a store. Owns: which store it is, and telling when a character comes to it or
## leaves. A place to play puts one into each of its stores.

var store := &""  ## as `Fitting.store`; empty at a counter that only hands things over
var title := ""
var wares: Array[String] = []  ## what such a counter hands over, one after the other


## Serves in `box`, in its own space.
static func in_box(p_store: StringName, box: AABB) -> StoreSpot:
	var made := StoreSpot.new()
	made.store = p_store
	var shape := BoxShape3D.new()
	shape.size = box.size
	var holder := CollisionShape3D.new()
	holder.shape = shape
	holder.position = box.get_center()
	made.add_child(holder)
	return made


## Only looks for characters; nothing bumps into it.
func _init() -> void:
	collision_layer = 0
	collision_mask = 0xFFFFFFFF
	monitorable = false
	body_entered.connect(_on_body.bind(true))
	body_exited.connect(_on_body.bind(false))


## Somebody on foot came or left.
func _on_body(body: Node3D, is_here: bool) -> void:
	if body is WalkingBody:
		EventBus.emit(StoreReached.new(self, body, is_here))
