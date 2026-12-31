class_name Loft
extends Flight
## The flight that the augment gives: it hovers and goes anywhere, but it never goes fast, or nobody would fit
## anything else.

## No faster than `Flight.SPEED`. Off, it is the toolkit's plain flight.
var is_slow := false


## See `TraversalMove`.
func step(delta: float) -> void:
	if is_slow:
		wish().fast = false
	super(delta)
