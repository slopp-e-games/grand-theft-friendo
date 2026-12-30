class_name Looks
extends RefCounted
## What a player's character looks like: one of the MakeHuman people, by number. Owns: which there are, and their
## walking moves, worked out ahead so that nobody's arrival stops the picture.

const PEOPLE_DIR := "res://assets/models/people/"
## The layer that characters are drawn on besides the first; paint falls on the first only.
const LAYER := 2

var _scenes: Array[PackedScene] = []
var _clips: Array[Dictionary] = []
var _task := -1
var _poses := {}


## Loads the people and starts on their moves, those of `ways` to get about included.
func _init(ways: Array[TraversalMove] = []) -> void:
	_poses = Traversal.poses(ways)
	for file in ResourceLoader.list_directory(PEOPLE_DIR):
		if file.ends_with(".glb"):
			_scenes.append(load(PEOPLE_DIR + file))
			_clips.append({})
	_task = WorkerThreadPool.add_group_task(_prepare, _scenes.size()) if not _scenes.is_empty() else -1


## Waits for the moves. Call before the first `dress`, and before the game ends.
func finish() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_group_task_completion(_task)
		_task = -1


## How many different ones there are.
func count() -> int:
	return maxi(_scenes.size(), 1)


## Gives a figure the look of this number.
func dress(figure: WalkerFigure, number: int) -> void:
	finish()
	if _scenes.is_empty():
		figure.wear_peg_figure()
		return
	var look := posmod(number, _scenes.size())
	var model: Node3D = _scenes[look].instantiate()
	var skeleton := _skeleton_of(model)
	model.set_meta(WalkerFigure.PREPARED, {"clips": _clips[look], "turn": BipedTurn.new(skeleton)})
	figure.wear(model, skeleton)
	for mesh in MeshNodeUtils.find_mesh_instances(model):
		mesh.layers = LAYER


## On a worker thread: the moves of one look, on a copy that nobody sees.
func _prepare(look: int) -> void:
	var model: Node3D = _scenes[look].instantiate()
	WalkerFigure.prepare(model, _skeleton_of(model), _poses)
	_clips[look] = model.get_meta(WalkerFigure.PREPARED)["clips"]
	model.free()


## The skeleton in a model.
static func _skeleton_of(model: Node3D) -> Skeleton3D:
	return model.find_children("*", "Skeleton3D", true, false)[0]
