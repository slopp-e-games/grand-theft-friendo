extends GutTest
## The rails of the Decks lie on what is built there, and stop where its walls are open.

var _rails: PlaceRails


## The Decks' rails, without the block.
func before_each() -> void:
	_rails = add_child_autofree(PlaceRails.new())
	var block: DecksBlock = autofree(DecksBlock.new())
	_rails.lay(block)


## The rails' ends and lengths.
func _lines() -> Array[GrindRail]:
	var out: Array[GrindRail] = []
	for line: RailLine in _rails.get_children():
		out.append(GrindRail.new(line.curve.get_baked_points()))
	return out


## One unbroken line goes down the whole spiral, on the middle of its inner wall.
func test_the_spiral_has_one_line_from_top_to_bottom() -> void:
	var tall := _lines().filter(func(line: GrindRail) -> bool: return line.at(line.length).y - line.at(0.0).y > 25.0)
	assert_eq(tall.size(), 1)
	var line: GrindRail = tall[0]
	for part in 40:
		var place := line.at(line.length * part / 39.0)
		assert_almost_eq(Vector2(place.x, place.z).distance_to(DecksPlan.COIL), DecksPlan.COIL_RADIUS - DecksPlan.COIL_WIDTH / 2.0 + PlaceRails.WALL_IN, 0.08)


## Nothing goes over the way from the deck into the spiral, or from the fast road.
func test_the_ways_in_are_open() -> void:
	for line in _lines():
		for part in 200:
			var place := line.at(line.length * part / 199.0)
			assert_false(absf(place.x) < 5.0 and absf(place.y - DecksPlan.DECK - 1.0) < 0.5 and place.z > -84.5 and place.z < -76.0, "deck %s" % place)  # deck (1.0, 15.0, -82.0)
			assert_false(absf(place.x) < 4.0 and absf(place.y - DecksPlan.FAST - 1.0) < 0.5 and place.z < -80.0 and place.z > -86.0, "fast road %s" % place)  # fast road (1.0, 29.0, -83.3)


## The opening's edge is one to go round: four rails that end where the next begins.
func test_the_opening_goes_round() -> void:
	var ends := {}
	for line in _lines():
		if absf(line.at(0.0).y - DecksPlan.DECK - DecksPlan.CURB - 1.1) < 0.01:
			for end: Vector3 in [line.at(0.0), line.at(line.length)]:
				var corner := end.snappedf(0.1)
				ends[corner] = ends.get(corner, 0) + 1
	assert_eq(ends.size(), 4)
	assert_eq(ends.values(), [2, 2, 2, 2])
