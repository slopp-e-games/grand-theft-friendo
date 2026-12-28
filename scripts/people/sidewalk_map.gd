class_name SidewalkMap
extends RefCounted
## Where people can walk: city-gen's sidewalks and corner pads joined at their ends, and the crosswalks between them.

const JOIN := 1.6  ## metres between two ends that count as one place
const CROSSING_REACH := 7.0  ## from a crossing's end to the sidewalk it belongs to


## One stretch between two places.
class Stretch:
	var line: PathLine
	var from := -1
	var to := -1
	var raise := 0.0  ## height of the walking surface above the ground
	var node := -1  ## of a crossing: its junction and index there, for StreetClaims
	var crossing := -1

var places: PackedVector2Array = PackedVector2Array()
var stretches: Array[Stretch] = []
var from_place := {}  ## place -> Array[Stretch] that start or end there


func _init(city: CityData) -> void:
	for strip: SidewalkStrip in city.sidewalks:
		if strip.curb_line.size() < 2 or strip.curb_line.size() != strip.outer_line.size():
			continue
		var middle := PackedVector2Array()
		for i in strip.curb_line.size():
			middle.append((strip.curb_line[i] + strip.outer_line[i]) / 2.0)
		_add(middle, SidewalkMeshBuilder.ROAD_Y_OFFSET + strip.curb_height)
	for junction: JunctionData in city.junctions:
		for crosswalk: CrosswalkData in junction.crosswalks:
			_add_crossing(crosswalk)


func _add(line: PackedVector2Array, raise: float) -> Stretch:
	var made := Stretch.new()
	made.line = PathLine.new(line)
	if made.line.length < 0.5:
		return null
	made.raise = raise
	made.from = _place_at(line[0])
	made.to = _place_at(line[-1])
	stretches.append(made)
	for end in [made.from, made.to]:
		(from_place.get_or_add(end, []) as Array).append(made)
	return made


func _add_crossing(crosswalk: CrosswalkData) -> void:
	var centre := Vector2.ZERO
	var reach := 0.0
	for corner in crosswalk.polygon:
		centre += corner / crosswalk.polygon.size()
	for corner in crosswalk.polygon:
		reach = maxf(reach, absf((corner - centre).dot(crosswalk.across)))
	var a := centre - crosswalk.across * reach
	var b := centre + crosswalk.across * reach
	var near := _nearest(a)
	var far := _nearest(b)
	if near < 0 or far < 0 or near == far:
		return
	var made := _add(PackedVector2Array([places[near], a, b, places[far]]), SidewalkMeshBuilder.ROAD_Y_OFFSET)
	if made != null:
		made.node = crosswalk.node_id
		made.crossing = crosswalk.id


func _place_at(at: Vector2) -> int:
	for i in places.size():
		if places[i].distance_to(at) < JOIN:
			return i
	places.append(at)
	return places.size() - 1


func _nearest(at: Vector2) -> int:
	var best := -1
	var least := CROSSING_REACH
	for i in places.size():
		var away := places[i].distance_to(at)
		if away < least:
			least = away
			best = i
	return best
