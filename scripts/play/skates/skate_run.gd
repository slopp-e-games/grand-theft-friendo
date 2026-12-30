class_name SkateRun
extends RefCounted
## What somebody on skates has going: links, and cans of paint. Owns: the rule that speed is the score. Each new
## rail, wall or trick that follows the last one without the street in between raises the top speed; a fall or a
## while on the street takes that away. There are no points.

## Metres a second: the top speed with nothing going, more of it for each link, and the most there is.
const TOP := 13.0
const PER_LINK := 1.0
const MOST := 22.0
## Added at once for a new link.
const LINK_PAYS := 0.6
## Seconds of rolling on the street that end the links.
const STREET_SECONDS := 1.5
const MOST_CANS := 3

## New rails, walls and tricks since the street, each counted once while it is among the last few.
var links := 0
## Full cans. One is a boost; a fresh tag fills one.
var cans := 1

## The last few things linked: the same one again, or back and forth between two, is worth nothing.
const REMEMBERED := 3
var _last: Array = []
var _tricks: Dictionary[StringName, int] = {}
var _on_street := 0.0


## The top speed now.
func top() -> float:
	return minf(TOP + links * PER_LINK, MOST)


## Counts `thing` (a rail, a wall, a trick's name) as a link. What it adds to the speed; 0 if it was just used.
func link(thing: Variant) -> float:
	_on_street = 0.0
	if _last.has(thing):
		return 0.0
	_last.append(thing)
	if _last.size() > REMEMBERED:
		_last.pop_front()
	links += 1
	return LINK_PAYS


## What a finished trick adds to the speed: `pays`, and less each time the same one is done in one run.
func trick(id: StringName, pays: float) -> float:
	var before: int = _tricks.get(id, 0)
	_tricks[id] = before + 1
	return pays / (1.0 + before) + (link(id) if before == 0 else 0.0)


## Time spent rolling on the street.
func roll(delta: float) -> void:
	_on_street += delta
	if _on_street >= STREET_SECONDS:
		lose()


## Off the street again.
func leave_street() -> void:
	_on_street = 0.0


## The run is over; the cans stay.
func lose() -> void:
	links = 0
	_last.clear()
	_tricks.clear()


## A fresh tag. False when every can is full.
func fill() -> bool:
	if cans >= MOST_CANS:
		return false
	cans += 1
	return true


## Uses a can. False when there is none.
func use_can() -> bool:
	if cans <= 0:
		return false
	cans -= 1
	return true
