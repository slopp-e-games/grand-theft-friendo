class_name Ways
extends RefCounted
## The ways to get about in this city besides walking. A new one is a class that extends the toolkit's `TraversalMove`
## and a line in this list; its keys, its poses and what other players see of it come along by themselves.


## Every way there is, all of them on. `Traversal.allow` switches one on or off for a player while the game runs.
static func of_getting_about() -> Traversal:
	return Traversal.new([
		# First, so that a jump on the skates or the board is not taken for a fall.
		StreetSkates.new(),
		HoverBoard.new(),
		SkateTrickKey.new(),
		Falling.new(),
		Landing.new(),
		Flight.new(),
		Jetpack.new(),
		Wingsuit.new(),
		Parachute.new(),
		WebSwing.new(),
		GrappleHook.new(),
	])
