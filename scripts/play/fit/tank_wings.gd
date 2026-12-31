class_name TankWings
extends Wingsuit
## The Wingpack's wings: the toolkit's wingsuit, whose jets burn what is in the tank (`TankJets`).

var _jets: TankJets


## `jets` are the ones in the same list of moves.
func _init(jets: TankJets) -> void:
	super()
	_jets = jets


## See `TraversalMove`.
func step(delta: float) -> void:
	if _jets.burning and traversal.has(_jets.id):
		_jets.use(delta)
	super(delta)
