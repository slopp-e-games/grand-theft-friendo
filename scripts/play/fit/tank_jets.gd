class_name TankJets
extends Jetpack
## The Wingpack's jets: a few seconds of fuel that are back as soon as the feet are on the ground. With `is_endless`
## it is the toolkit's plain jetpack.

const SECONDS := 5.0
const TOLD_IN := 20  ## parts of the tank, so that not every step tells

var is_endless := true
var left := SECONDS

var _told := TOLD_IN


## Only with something in the tank.
func pressed() -> void:
	if is_endless or left > 0.0:
		super()


## Asked while the feet have the body: that is where it fills up.
func takes_over() -> bool:
	if walker.grounded and left < SECONDS:
		left = SECONDS
		_tell()
	return false


## Up, for as long as it burns.
func step(delta: float) -> void:
	super(delta)
	use(delta)


## Takes so many seconds of burning out of the tank; the last of it puts the jets out. The wings call it too.
func use(seconds: float) -> void:
	if is_endless:
		return
	left = maxf(left - seconds, 0.0)
	_tell()
	if left <= 0.0:
		released()


## Tells how full it is, a step of the gauge at a time.
func _tell() -> void:
	var now := ceili(left / SECONDS * TOLD_IN)
	if now != _told:
		_told = now
		EventBus.emit(JetFuelChanged.new(float(now) / TOLD_IN))
