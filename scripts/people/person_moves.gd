class_name PersonMoves
extends RefCounted
## The toolkit's stock two-legged moves, made to fit one body's proportions. Owns: which moves people use and how
## long their steps are.

const WALK := &"walk"
const IDLE := &"idle"
## The stock walk is a short-stepped one; feet reach this much further, so a walking pace is not a scurry.
const STRIDE := 1.35

var library := AnimationLibrary.new()
## Metres a second at which the walk's feet stay where they are put down.
var walk_speed := 1.0


func _init(skeleton: Skeleton3D) -> void:
	var made := moves()
	var reach := 0.0
	var seconds := 0.0
	for key: Dictionary in made[WALK]["keys"]:
		seconds += key["t"]
		for foot in ["foot_l", "foot_r"]:
			reach = maxf(reach, absf(key.get(foot, {}).get("fwd", 0.0)))
	library.add_animation(WALK, BipedMoves.build(skeleton, made[WALK]))
	library.add_animation(IDLE, BipedMoves.build(skeleton, made[IDLE]))
	var hip := skeleton.get_bone_global_rest(skeleton.find_bone("thigh_l")).origin
	var ankle := skeleton.get_bone_global_rest(skeleton.find_bone("foot_l")).origin
	walk_speed = 2.0 * reach * hip.distance_to(ankle) / seconds


## The moves themselves by name, for a crowd that isn't posed bone by bone.
static func moves() -> Dictionary:
	var stock := BipedMoves.load_moves()
	var walk: Dictionary = stock["walk"].duplicate(true)
	for key: Dictionary in walk["keys"]:
		for foot in ["foot_l", "foot_r"]:
			if key.get(foot, {}).has("fwd"):
				key[foot]["fwd"] *= STRIDE
	return {WALK: walk, IDLE: stock["idle"]}


## A player on `skeleton` with these moves; many people can share them.
func player_for(skeleton: Skeleton3D) -> AnimationPlayer:
	var player := AnimationPlayer.new()
	skeleton.add_child(player)
	player.root_node = player.get_path_to(skeleton)
	player.add_animation_library(&"", library)
	player.playback_default_blend_time = 0.2
	return player
