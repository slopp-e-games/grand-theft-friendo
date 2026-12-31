class_name FitHud
extends CanvasLayer
## What the player's fittings tell while they are used: the jets' fuel, and the ring of paint around the view from
## inside a tag. Nothing is drawn when neither is in use.

const RING := preload("res://scripts/play/eyes/paint_ring.gdshader")
const SAYS_S := 2.0  ## how long a line stays that says why nothing happened

var _fuel := ProgressBar.new()
var _ring := ColorRect.new()
var _line := Label.new()
var _hides: Tween


## Under the menus.
func _init() -> void:
	layer = 1


## Listens while it is there.
func _enter_tree() -> void:
	EventBus.subscribe(JetFuelChanged, _on_fuel)
	EventBus.subscribe(PaintEyesLooked, _on_looked)


## Stops.
func _exit_tree() -> void:
	EventBus.unsubscribe(JetFuelChanged, _on_fuel)
	EventBus.unsubscribe(PaintEyesLooked, _on_looked)


## All of it hidden.
func _ready() -> void:
	_ring.material = ShaderMaterial.new()
	(_ring.material as ShaderMaterial).shader = RING
	_ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ring)
	_fuel.show_percentage = false
	_fuel.max_value = 1.0
	_fuel.custom_minimum_size = Vector2(180, 8)
	_fuel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 60)
	add_child(_fuel)
	_line.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 50)
	_line.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_line.add_theme_constant_override(&"outline_size", 8)
	_line.add_theme_color_override(&"font_outline_color", Color.BLACK)
	add_child(_line)
	for part: Control in [_ring, _fuel, _line]:
		part.hide()


## Shown until it is full again.
func _on_fuel(event: JetFuelChanged) -> void:
	_fuel.value = event.share
	_fuel.visible = event.share < 1.0


## In a tag, out of it, or there was none.
func _on_looked(event: PaintEyesLooked) -> void:
	if _hides != null:
		_hides.kill()
	_ring.visible = event.which > 0
	_line.visible = event.which != PaintEyesLooked.STOPPED
	if event.which > 0:
		(_ring.material as ShaderMaterial).set_shader_parameter(&"colour", event.colour)
		(_ring.material as ShaderMaterial).set_shader_parameter(&"aspect", _ring.size.aspect())
		_line.text = "Tag %d of %d, %.0f m away" % [event.which, event.count, event.metres]  # Tag 2 of 5, 34 m away
	elif event.which == PaintEyesLooked.NOTHING_NEAR:
		_line.text = "No tag within %.0f m. Spray one with F." % PaintEyes.REACH  # No tag within 90 m. Spray one with F.
		_hides = create_tween()
		_hides.tween_interval(SAYS_S)
		_hides.tween_callback(_line.hide)
