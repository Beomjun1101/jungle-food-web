class_name SpeedCheck
extends RefCounted
## Tries the pictures from best to simplest and stops at the first one that runs smoothly.

const ROUNDS := [["High", 2, true], ["Medium", 1, true], ["Low", 0, true], ["Low, no mist", 0, false]]
const WARM := 2.5              ## seconds that do not count: shaders are built and plants arrive
const LONG := 3.0
const GOOD := 50.0             ## frames per second on average
const STEADY := 28.0           ## and in the slowest moments

var round_ := 0
var quality := 2
var mist := true
var done := false
var lines: Array = []
var _time := 0.0
var _frames: Array = []
var _first := 0
var _far := 0.0

## first: the round to begin with. A web page never tries High.
func _init(first := 0) -> void:
	round_ = first
	_first = first
	quality = ROUNDS[first][1]
	mist = ROUNDS[first][2]

func step(dt: float) -> void:
	if done: return
	_time += minf(dt, 0.1) if _frames.is_empty() else dt   # a long stop while shaders are built is not the real speed
	if _time < WARM: return
	_frames.append(dt)
	if _time < WARM + LONG or _frames.size() < 8: return
	_frames.sort()
	var sum := 0.0
	for f: float in _frames: sum += f
	var mean := _frames.size() / maxf(sum, 0.0001)
	var worst: float = 1.0 / maxf(_frames[mini(_frames.size() - 1, int(_frames.size() * 0.95))], 0.0001)
	lines.append("%s: %d frames per second, slowest %d" % [ROUNDS[round_][0], roundi(mean), roundi(worst)])
	if (mean >= GOOD and worst >= STEADY) or round_ == ROUNDS.size() - 1:
		done = true
		return
	round_ += 1
	quality = ROUNDS[round_][1]
	mist = ROUNDS[round_][2]
	again()

## Measure this picture again from the start.
func again() -> void:
	_time = 0.0
	_frames.clear()

## How much of the whole check is behind you. It never goes back.
func part() -> float:
	_far = maxf(_far, 1.0 if done else clampf((round_ - _first + clampf(_time / (WARM + LONG), 0.0, 1.0)) / (ROUNDS.size() - _first), 0.0, 1.0))
	return _far

func report(chip: String, gigabytes: int, system: String, window: Vector2i) -> String:
	return "Jungle Food Web speed check\n%s, memory %s, %s\nWindow %d x %d\n%s\nChosen: %s" % [chip, "%d GB" % gigabytes if gigabytes > 0 else "unavailable", system, window.x, window.y, "\n".join(lines), ROUNDS[round_][0]]
