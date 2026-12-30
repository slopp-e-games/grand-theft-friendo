class_name SignSheet
extends RefCounted
## The picture that all the Decks' signs are cut from, drawn when the block is made: plain shop words, and a script
## nobody can read, made of strokes between nine points. Owns: the words, the made-up letters and the neon look.
## No real brand, shop or script.

const PIXELS := Vector2i(2048, 3072)
const WIDE := 32  ## signs in the upper third, four times as wide as high
const TALL := 16  ## under them, four times as high as wide
const WORDS: Array[String] = ["NOODLES", "ROOMS", "PAWN", "PARTS", "TEA", "CLINIC", "LAUNDRY", "ARCADE", "FISH", "BATHS",
	"REPAIR", "KEYS", "GRILL", "HATS", "BREAD", "TIRES", "RADIO", "SOUP", "TAILOR", "LAMPS"]
const COLOURS: Array[Color] = [Color(1.0, 0.24, 0.47), Color(0.24, 0.9, 1.0), Color(1.0, 0.67, 0.2), Color(0.47, 1.0, 0.59),
	Color(1.0, 0.31, 0.24), Color(0.75, 0.47, 1.0), Color(1.0, 0.92, 0.78), Color(0.31, 0.55, 1.0)]

var _random := RandomNumberGenerator.new()
var _font := FontVariation.new()


## Hands the finished picture to `done`.
func draw(done: Callable) -> void:
	_font.base_font = ThemeDB.fallback_font
	_font.variation_embolden = 0.9
	CanvasTextureBaker.shared().request(PIXELS, _paint, done)


## Where sign `index` is on the sheet, 0 to 1.
static func place(index: int, tall: bool) -> Rect2:
	if tall:
		var t := posmod(index, TALL)
		return Rect2((t % 8) / 8.0, (1 + t / 8) / 3.0, 1.0 / 8.0, 1.0 / 3.0).grow(-0.001)
	var i := posmod(index, WIDE)
	return Rect2((i % 4) / 4.0, (i / 4) / 24.0, 1.0 / 4.0, 1.0 / 24.0).grow(-0.001)


## The colour most of a sign's light has.
static func colour(index: int, tall: bool) -> Color:
	return COLOURS[(posmod(index, TALL if tall else WIDE) * 3 + int(tall)) % 8]


## Everything on the sheet.
func _paint(canvas: CanvasItem) -> void:
	_random.seed = 11
	canvas.draw_rect(Rect2(Vector2.ZERO, PIXELS), Color(0.02, 0.02, 0.03))
	for i in WIDE:
		_wide(canvas, Rect2((i % 4) * 512.0, (i / 4) * 128.0, 512.0, 128.0), i)
	for i in TALL:
		_tall(canvas, Rect2((i % 8) * 256.0, 1024.0 * (1 + i / 8), 256.0, 1024.0), i)


## A sign over a shop: a word with a line of small letters, or two to four big letters.
func _wide(canvas: CanvasItem, frame: Rect2, index: int) -> void:
	var ink := _board(canvas, frame, index, false)
	var second := COLOURS[(index * 5 + 2) % 8] if ink != Color.BLACK else Color.BLACK
	if index < WORDS.size():
		_word(canvas, WORDS[index], frame.position + Vector2(frame.size.x / 2.0, 62.0), 74, frame.size.x - 60.0, ink)
		for k in 9:
			_letter(canvas, Rect2(frame.position + Vector2(68.0 + k * 42.0, 82.0), Vector2(30, 30)), second, 3.5)
	else:
		var count := 3 + index % 3
		for k in count:
			_letter(canvas, Rect2(frame.position + Vector2(256.0 + (k - count / 2.0) * 104.0 + 6.0, 18.0), Vector2(92, 92)), ink if k % 2 else second, 9.0)


## A sign that sticks out over the street, read from the top down.
func _tall(canvas: CanvasItem, frame: Rect2, index: int) -> void:
	var ink := _board(canvas, frame, index, true)
	var second := COLOURS[(index * 5 + 4) % 8] if ink != Color.BLACK else Color.BLACK
	if index % 2 == 0:
		var word := WORDS[(index * 3) % WORDS.size()]
		var step := minf(190.0, 940.0 / word.length())
		for k in word.length():
			_word(canvas, word[k], frame.position + Vector2(128.0, 512.0 + (k - word.length() / 2.0 + 0.5) * step + step * 0.33), int(step * 0.95), 190.0, ink)
	else:
		for k in 4:
			_letter(canvas, Rect2(frame.position + Vector2(38.0, 48.0 + k * 236.0), Vector2(180, 210)), ink if k % 3 else second, 15.0)


## The board: a lit panel with dark writing, or a dark one with a neon frame. Returns the colour to write in.
func _board(canvas: CanvasItem, frame: Rect2, index: int, tall: bool) -> Color:
	var tint := colour(index, tall)
	var inner := frame.grow(-7.0)
	if index % 4 == 1:
		for k in 6:
			canvas.draw_rect(frame.grow(-2.0 - k * minf(frame.size.x, frame.size.y) * 0.055), Color(tint * (0.3 + k * 0.07), 1.0))
		canvas.draw_rect(inner.grow(-3.0), Color(0.05, 0.03, 0.05), false, 3.0)
		return Color.BLACK
	_tube(canvas, PackedVector2Array([inner.position, Vector2(inner.end.x, inner.position.y), inner.end, Vector2(inner.position.x, inner.end.y), inner.position]), tint, 4.0)
	return tint


## One line of a neon tube: a white core in its colour in a haze of it.
func _tube(canvas: CanvasItem, line: PackedVector2Array, tint: Color, width: float) -> void:
	if tint != Color.BLACK:
		for halo: Array in [[5.0, 0.05], [3.2, 0.09], [2.0, 0.16]]:
			canvas.draw_polyline(line, Color(tint, halo[1]), width * halo[0], true)
	canvas.draw_polyline(line, tint if tint != Color.BLACK else Color(0.05, 0.03, 0.05), width, true)
	if tint != Color.BLACK:
		canvas.draw_polyline(line, tint.lerp(Color.WHITE, 0.55), width * 0.4, true)


## A word around `middle`, its foot on that line, no wider than `room`.
func _word(canvas: CanvasItem, word: String, middle: Vector2, size: int, room: float, tint: Color) -> void:
	var width := _font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if width > room:
		size = int(size * room / width)
		width = _font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at := middle - Vector2(width / 2.0, 0.0)
	var ink := tint if tint != Color.BLACK else Color(0.05, 0.03, 0.05)
	if tint != Color.BLACK:
		for halo: Array in [[22, 0.06], [14, 0.1], [8, 0.16]]:
			canvas.draw_string_outline(_font, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, size, halo[0], Color(tint, halo[1]))
		ink = tint.lerp(Color.WHITE, 0.25)
	canvas.draw_string(_font, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink)


## One made-up letter: three to five strokes between points of a 3 by 3 grid, never through the middle one.
func _letter(canvas: CanvasItem, box: Rect2, tint: Color, width: float) -> void:
	var rim: Array[int] = [0, 1, 2, 3, 5, 6, 7, 8]
	var spot := func(k: int) -> Vector2: return box.position + box.size * Vector2(0.12 + 0.38 * (k % 3), 0.12 + 0.38 * (k / 3))
	for stroke in _random.randi_range(3, 5):
		var a := rim[_random.randi() % 8]
		var ends := range(9).filter(func(k: int) -> bool:
			return k != a and k != 4 and k != 8 - a and (k % 3 == a % 3 or k / 3 == a / 3 or _random.randf() < 0.25))
		if not ends.is_empty():
			_tube(canvas, PackedVector2Array([spot.call(a), spot.call(ends[_random.randi() % ends.size()])]), tint, width)
	if _random.randf() < 0.45:
		var ring := PackedVector2Array()
		var middle: Vector2 = spot.call(rim[_random.randi() % 8])
		for k in 13:
			ring.append(middle + Vector2.from_angle(k * TAU / 12.0) * box.size.x * 0.11)
		_tube(canvas, ring, tint, width * 0.8)
