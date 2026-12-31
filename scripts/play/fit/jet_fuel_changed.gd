class_name JetFuelChanged
extends RefCounted
## EventBus: the player's own jets have this much fuel now, 0 to 1. Raised once for each step of the gauge.

var share: float


## How full.
func _init(p_share: float) -> void:
	share = p_share
