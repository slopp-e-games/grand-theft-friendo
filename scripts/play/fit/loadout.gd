class_name Loadout
extends RefCounted
## What the player at this machine has fitted: one thing to a slot, or everything at once, which is how a new player
## starts. Owns: the rules of the slots, and keeping the set from one run of the game to the next.
##
## Everything comes from the stores for nothing so far, so there is no list of what somebody owns.

const DOC := &"loadout"

## All moves at once and no slots, for trying things out. Fitting anything ends it.
var everything := true

var _fitted: Dictionary[StringName, Fitting] = {}  ## slot -> what fills it
var _service: PersistenceService
var _is_kept := true


## Keeps the set with `service`; `kept` off is for a run that was told what to have.
func _init(service: PersistenceService, kept := true) -> void:
	_service = service
	_is_kept = kept
	if not service.has_type(DOC):
		service.register_type(DocumentType.make(DOC, 1, PersistRef.Owner.PROFILE))
	EventBus.subscribe(FitRequested, _on_fit_requested)


## Stops listening.
func finish() -> void:
	EventBus.unsubscribe(FitRequested, _on_fit_requested)


## Reads the set of last time, if there is one. What this version doesn't know is left out.
func recall() -> void:
	if not _is_kept:
		return
	var read: PersistResult = await _service.load_document(_service.profiles.ref(0, DOC))
	if not read.is_ok() or not read.payload is Dictionary:
		return
	var kept: Dictionary = read.payload
	take(kept.get("fitted", []) if kept.get("fitted") is Array else [], kept.get("everything", true) == true)


## Has exactly these, by their ids; where two want one slot the later one gets it.
func take(ids: Array, all_at_once := false) -> void:
	_fitted.clear()
	for id: Variant in ids:
		var fitting := Fitting.of(StringName(str(id)))
		if fitting != null:
			_put_in(fitting)
	everything = all_at_once
	EventBus.emit(LoadoutChanged.new(self))


## Puts something in; whatever was in any of its slots comes out.
func fit(id: StringName) -> void:
	var fitting := Fitting.of(id)
	if fitting == null:
		return
	everything = false
	_put_in(fitting)
	_changed()


## Takes something out.
func take_out(id: StringName) -> void:
	everything = false
	_clear(Fitting.of(id))
	_changed()


## Everything at once, or the player's own set again.
func have_everything(on: bool) -> void:
	everything = on
	_changed()


## What fills a slot, or null.
func in_slot(slot: StringName) -> Fitting:
	return _fitted.get(slot)


## Whether it is in, whatever `everything` says.
func is_fitted(id: StringName) -> bool:
	return _fitted.values().any(func(fitting: Fitting) -> bool: return fitting.id == id)


## The ids of what is in, from head to foot.
func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for slot in Fitting.SLOTS:
		if _fitted.has(slot) and not out.has(_fitted[slot].id):
			out.append(_fitted[slot].id)
	return out


## What would have to come out for this one, by name.
func in_the_way_of(fitting: Fitting) -> PackedStringArray:
	var out := PackedStringArray()
	for slot in fitting.slots:
		var there := in_slot(slot)
		if there != null and there != fitting and not out.has(there.shown):
			out.append(there.shown)
	return out


## Switches the moves that come from stores on and off. All others are everybody's.
func give_moves(traversal: Traversal) -> void:
	var on: Dictionary[StringName, bool] = {}
	for fitting in Fitting.all():
		for move in fitting.moves:
			on[move] = on.get(move, false) or everything or is_fitted(fitting.id)
	for move in on:
		if traversal.has(move) != on[move]:
			traversal.allow(move, on[move])


## Fills its slots.
func _put_in(fitting: Fitting) -> void:
	for slot in fitting.slots:
		_clear(in_slot(slot))
	for slot in fitting.slots:
		_fitted[slot] = fitting


## Empties every slot that it fills.
func _clear(fitting: Fitting) -> void:
	for slot in Fitting.SLOTS:
		if fitting != null and in_slot(slot) == fitting:
			_fitted.erase(slot)


## Writes it down and tells everybody.
func _changed() -> void:
	if _is_kept:
		_service.save_document(_service.profiles.ref(0, DOC), {"everything": everything, "fitted": ids()})
	EventBus.emit(LoadoutChanged.new(self))


## A button.
func _on_fit_requested(event: FitRequested) -> void:
	match event.want:
		FitRequested.Want.FIT:
			fit(event.id)
		FitRequested.Want.TAKE_OUT:
			take_out(event.id)
		_:
			have_everything(event.want == FitRequested.Want.EVERYTHING)
