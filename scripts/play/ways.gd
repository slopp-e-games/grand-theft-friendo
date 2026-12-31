class_name Ways
extends RefCounted
## The ways to get about in this city besides walking. A new one is a class that extends the toolkit's `TraversalMove`
## and a line in this list; its keys, its poses and what other players see of it come along by themselves.


## Every way there is, all of them on. `Traversal.allow` switches one on or off for a player while the game runs;
## `Loadout` does that by what somebody has fitted.
static func of_getting_about() -> Traversal:
	var jets := TankJets.new()
	return Traversal.new([
		# First, so that a jump on the skates or the board is not taken for a fall.
		StreetSkates.new(),
		HoverBoard.new(),
		SkateTrickKey.new(),
		# Before the fall, so that the tank is filled on every step on the ground.
		jets,
		Falling.new(),
		Landing.new(),
		Loft.new(),
		TankWings.new(jets),
		Parachute.new(),
		WebSwing.new(),
		GrappleHook.new(),
		PaintEyes.new(),
	])


## Whether flight and jets keep to what the augment and the pack can do, or do all that they can.
static func hold_back(traversal: Traversal, on: bool) -> void:
	for move in traversal.moves():
		if move is Loft:
			(move as Loft).is_slow = on
		elif move is TankJets:
			(move as TankJets).is_endless = not on
