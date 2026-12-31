extends GutTest
## The slots: what pushes out what, which moves come and go with it, that a set outlives the game, what others can see
## of it, and the three things that behave differently when they are fitted: slow flight, a tank, and eyes in the paint.

const TICK := 1.0 / 60.0
const HOME := "user://test_fittings"

var _walker: ThirdPersonWalker
var _ways: Traversal
var _loadout: Loadout


## Somebody on a wide floor who has everything.
func before_each() -> void:
	EventBus.reset()
	DirAccess.make_dir_recursive_absolute(HOME)
	OS.move_to_trash(ProjectSettings.globalize_path(HOME))
	var solid := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(300, 1, 300)
	solid.add_child(shape)
	solid.position.y = -0.5
	add_child_autofree(solid)
	_ways = Ways.of_getting_about()
	_loadout = Loadout.new(PersistenceService.new(MemoryBackend.new()))
	_walker = ThirdPersonWalker.new()
	_walker.mover = _ways
	add_child_autofree(_walker)
	_walker.set_physics_process(false)
	await wait_physics_frames(2)
	await _go(0.1)


## Lets go of what listens.
func after_each() -> void:
	_loadout.finish()


## Lets time pass with the stick held `push` (x right, y ahead).
func _go(seconds: float, push := Vector2.ZERO, running := false) -> void:
	for tick in roundi(seconds / TICK):
		var way := Basis(Vector3.UP, _walker.view_yaw()) * Vector3(push.x, 0.0, -push.y)
		_walker.walk(way, running, TICK)
		await get_tree().physics_frame


## The moves that come from stores and that the player has now.
func _has() -> Array[StringName]:
	_loadout.give_moves(_ways)
	Ways.hold_back(_ways, not _loadout.everything)
	var out: Array[StringName] = []
	for id: StringName in [&"flight", &"web_swing", &"paint_eyes", &"grapple", &"parachute", &"wingsuit", &"jetpack"]:
		if _ways.has(id):
			out.append(id)
	return out


## Every row names slots and moves that exist.
func test_the_rows_make_sense() -> void:
	assert_eq(Fitting.all().size(), 6)
	for fitting in Fitting.all():
		assert_true(fitting.slots.all(func(slot: StringName) -> bool: return Fitting.SLOTS.has(slot)), fitting.shown)
		assert_true(fitting.moves.all(func(move: StringName) -> bool: return _ways.has(move)), fitting.shown)
		assert_true(StoreScreen.TITLES.has(fitting.store), fitting.shown)


## Nobody loses a move until they fit something; the street moves are everybody's for good.
func test_everything_until_something_is_fitted() -> void:
	assert_eq(_has().size(), 7)
	_loadout.fit(&"grapple")
	assert_eq(_has(), [&"grapple"] as Array[StringName])
	assert_true(_ways.has(&"skates") and _ways.has(&"board") and _ways.has(&"fall"))
	_loadout.have_everything(true)
	assert_eq(_has().size(), 7)
	_loadout.have_everything(false)
	assert_eq(_loadout.ids(), [&"grapple"] as Array[StringName], "the own set is still there")


## One thing to a slot; the Loft wants the back as well.
func test_what_pushes_out_what() -> void:
	for id: StringName in [&"threadwrists", &"grapple", &"wingpack", &"paint_eyes"]:
		_loadout.fit(id)
	assert_eq(_loadout.ids(), [&"paint_eyes", &"threadwrists", &"wingpack", &"grapple"] as Array[StringName])
	assert_eq(_loadout.in_the_way_of(Fitting.of(&"loft")), PackedStringArray(["Wingpack"]))
	_loadout.fit(&"loft")
	assert_eq(_loadout.ids(), [&"paint_eyes", &"threadwrists", &"loft", &"grapple"] as Array[StringName])
	assert_false(_has().has(&"jetpack"))
	_loadout.fit(&"parachute")
	assert_false(_loadout.is_fitted(&"loft"), "out of all three slots")
	assert_null(_loadout.in_slot(&"legs"))
	assert_eq(_has(), [&"web_swing", &"paint_eyes", &"grapple", &"parachute"] as Array[StringName])
	_loadout.take_out(&"parachute")
	assert_false(_has().has(&"parachute"))


## Another start of the game, from the same folder on the disk.
func test_a_set_outlives_the_game() -> void:
	var first := Loadout.new(PersistenceService.new(LocalFileBackend.new(HOME)))
	await first.recall()
	assert_true(first.everything, "a new player")
	first.fit(&"loft")
	first.fit(&"paint_eyes")
	first.finish()
	await wait_process_frames(2)
	var second := Loadout.new(PersistenceService.new(LocalFileBackend.new(HOME)))
	await second.recall()
	second.finish()
	assert_false(second.everything)
	assert_eq(second.ids(), [&"paint_eyes", &"loft"] as Array[StringName])


## What is written there by hand, or by a newer game, breaks nothing.
func test_nonsense_is_left_out() -> void:
	_loadout.take(["loft", "no_such_thing", 7])
	assert_eq(_loadout.ids(), [&"loft"] as Array[StringName])


## A move that is taken away ends while it is in use.
func test_taking_it_out_in_the_air() -> void:
	_ways.start(&"flight")
	await _go(1.0)
	_loadout.fit(&"grapple")
	_has()
	assert_ne(_ways.current.id if _ways.current != null else &"", &"flight")


## The augment never flies fast; the plain move does.
func test_the_loft_is_slow() -> void:
	var paces: Array[float] = []
	for slow: bool in [false, true]:
		_walker.global_position = Vector3(0, 40, 0)
		Ways.hold_back(_ways, slow)
		_ways.start(&"flight")
		await _go(1.6, Vector2(0, 1), true)
		paces.append(_walker.velocity.length())
	assert_gt(paces[0], 35.0)
	assert_lt(paces[1], Flight.SPEED + 0.5)


## The tank runs dry, stays dry in the air, and is full again on the ground.
func test_the_tank() -> void:
	_loadout.fit(&"wingpack")
	_has()
	var jets: TankJets = _ways.moves().filter(func(move: TraversalMove) -> bool: return move is TankJets)[0]
	_walker.global_position.y = 60.0
	_walker.grounded = false
	await _go(0.4)
	_ways.press(&"jetpack")
	assert_eq(_ways.current, jets)
	await _go(TankJets.SECONDS + 0.3)
	assert_ne(_ways.current, jets, "dry")
	_ways.press(&"jetpack")
	assert_ne(_ways.current, jets, "still dry")
	_walker.global_position.y = 0.3
	_walker.velocity = Vector3.ZERO
	await _go(2.0)
	assert_eq(jets.left, TankJets.SECONDS)


## Others see what is fitted from the numbers they are sent anyway.
func test_it_shows_on_the_figure() -> void:
	var figure := WalkerFigure.new()
	add_child_autofree(figure)
	figure.wear_peg_figure()
	var marks := FitMarks.new(figure, _ways.moves())
	_loadout.fit(&"threadwrists")
	_loadout.fit(&"wingpack")
	_has()
	var sent := TraversalState.new()
	sent.from_bytes(_ways.state.to_bytes(Vector3.ZERO), 0, Vector3.ZERO)
	marks.show(sent)
	assert_eq(marks.shown(), [&"threadwrists", &"wingpack"] as Array[StringName])
	sent.move = 5
	marks.show(sent)
	assert_eq(marks.shown(), [&"threadwrists"] as Array[StringName], "the wings are out, so the pack isn't on the back")


## The eyes go to the nearest tag, on to the next, never into the wall, and back.
func test_looking_out_of_paint() -> void:
	var world := OpenWorld.new()
	var changes := WorldChanges.new(world)
	var paint := SprayPaint.new(world, changes)
	add_child_autofree(world)
	add_child_autofree(paint)
	var eyes: PaintEyes = _ways.moves().filter(func(move: TraversalMove) -> bool: return move is PaintEyes)[0]
	eyes.paint = paint
	_ways.press(&"paint_eyes")
	assert_null(_ways.current, "no tag, nothing to look out of")
	for place: Vector3 in [Vector3(0, 2, -30), Vector3(6, 14, 0), Vector3(0, 2, 500)]:
		changes.set_value(WorldChanges.new_key(), NetWriter.new().u8(1).vector3(place).vector3(Vector3.RIGHT).u8(2).bytes())
	_ways.press(&"paint_eyes")
	assert_eq(_ways.current, eyes)
	await _go(0.1)
	var camera := get_viewport().get_camera_3d()
	assert_ne(camera, _walker.camera)
	assert_almost_eq(camera.global_position, Vector3(6.0 + PaintEyes.OUT, 14, 0), Vector3.ONE * 0.01)
	assert_gt((-camera.global_basis.z).x, 0.99, "straight out of the wall")
	_walker.turn_view(Vector2(3.0, 0.0))
	await _go(0.05)
	assert_gt((-camera.global_basis.z).x, 0.1, "not into it")
	await _go(0.2, Vector2(1, 0))
	assert_almost_eq(camera.global_position, Vector3(PaintEyes.OUT, 2, -30), Vector3.ONE * 0.01, "one push, one tag; the far one is out of reach")
	assert_lt(_walker.global_position.length(), 0.1, "the body stands")
	_ways.press(&"paint_eyes")
	assert_null(_ways.current)
	assert_eq(get_viewport().get_camera_3d(), _walker.camera)
