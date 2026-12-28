class_name Weather
extends RefCounted
## The weather over the forest. It is always on its way from one kind to the next: clouds build
## up through the afternoon, rain comes, and the leaves stay wet long after it. Every value moves
## slowly, so nothing you see or hear jumps. Known by its seed, so all players of a world share it.

const KINDS := {
	"clear": {"cloud": 0.06, "rain": 0.0, "storm": 0.0, "wind": 0.45, "long": [2.0, 6.0]},
	"some cloud": {"cloud": 0.38, "rain": 0.0, "storm": 0.0, "wind": 0.6, "long": [1.5, 5.0]},
	"overcast": {"cloud": 0.82, "rain": 0.0, "storm": 0.0, "wind": 0.7, "long": [1.0, 3.5]},
	"light rain": {"cloud": 0.85, "rain": 0.35, "storm": 0.0, "wind": 0.6, "long": [0.6, 2.5]},
	"heavy rain": {"cloud": 0.97, "rain": 0.92, "storm": 0.1, "wind": 1.0, "long": [0.5, 1.8]},
	"storm": {"cloud": 1.0, "rain": 1.0, "storm": 1.0, "wind": 1.5, "long": [0.5, 1.4]},
	"after rain": {"cloud": 0.5, "rain": 0.0, "storm": 0.0, "wind": 0.3, "long": [0.8, 2.0]},
}
## What may follow, and how likely: [calm hours, hot afternoon hours].
const NEXT := {
	"clear": {"some cloud": [3.0, 3.0], "overcast": [0.4, 1.2]},
	"some cloud": {"clear": [2.6, 0.9], "overcast": [1.1, 2.6]},
	"overcast": {"some cloud": [2.0, 0.8], "light rain": [1.1, 1.3], "heavy rain": [0.35, 1.3], "storm": [0.1, 0.8]},
	"light rain": {"after rain": [2.0, 1.4], "heavy rain": [0.4, 1.2], "overcast": [0.7, 0.4]},
	"heavy rain": {"after rain": [1.6, 1.4], "light rain": [1.2, 1.0], "storm": [0.1, 0.8]},
	"storm": {"light rain": [1.4, 1.4], "after rain": [1.0, 1.0]},
	"after rain": {"clear": [1.6, 0.9], "some cloud": [1.4, 1.4]},
}

var now := {"rain": 0.0, "cloud": 0.2, "storm": 0.0, "wet": 0.4, "warmth": 0.5, "mist": 0.4, "wind": Vector2(0.5, 0.2)}
var kind := "clear"
var _left := 3.0                  ## hours until it changes
var _turn := 0.0                  ## where the wind is going
var _dawn := 0.5                  ## how thick the next morning mist will be
var _rng := RandomNumberGenerator.new()

func _init(luck := 1) -> void:
	_rng.seed = hash([luck, "weather"])
	kind = ["clear", "some cloud", "clear", "overcast"][_rng.randi() % 4]
	_left = _rng.randf_range(2.0, 5.0)
	_turn = _rng.randf() * TAU
	_dawn = _rng.randf()
	now.wind = Vector2.from_angle(_turn) * 0.5
	now.cloud = KINDS[kind].cloud
	now.wet = _rng.randf_range(0.3, 0.55)
	now.mist = _dawn

func step(hours: float, at_hour: float) -> void:
	while hours > 1e-9:
		var h := minf(hours, 0.1)
		hours -= h
		_small(h, at_hour)
		at_hour = fposmod(at_hour + h, 24.0)

func _small(h: float, at: float) -> void:
	_left -= h
	if _left <= 0.0: _change(at)
	var k: Dictionary = KINDS[kind]
	now.cloud = move_toward(now.cloud, k.cloud, h * 0.8)
	# rain waits for its clouds
	now.rain = move_toward(now.rain, k.rain if now.cloud > k.cloud - 0.25 else 0.0, h * 1.6)
	now.storm = move_toward(now.storm, k.storm if now.rain > 0.6 else 0.0, h * 2.0)
	var sun := maxf(0.0, sin((at - 6.0) / 12.0 * PI))
	now.warmth = move_toward(now.warmth, clampf(0.25 + 0.6 * sun - 0.35 * now.rain - 0.12 * now.cloud, 0.0, 1.0), h * 0.25)
	# leaves dry in the sun, and dew falls before dawn
	var dry: float = (0.09 + 0.28 * sun * (1.0 - 0.7 * now.cloud))
	var dew := 0.10 if at > 2.0 and at < 6.5 else 0.0
	now.wet = clampf(now.wet + h * (now.rain * 1.5 + dew - dry * (now.wet - 0.12)), 0.0, 1.0)
	if at > 14.0 and at < 14.0 + h * 1.5: _dawn = _rng.randf()
	var steam: float = 0.25 * now.wet if kind == "after rain" else 0.0
	now.mist = move_toward(now.mist, clampf(_dawn * 0.75 + steam + 0.15 * now.wet, 0.0, 1.0), h * 0.35)
	_turn += _rng.randfn(0.0, 0.25) * sqrt(h)
	now.wind = now.wind.lerp(Vector2.from_angle(_turn) * float(k.wind), minf(1.0, h * 1.5))

func _change(at: float) -> void:
	var hot := smoothstep(11.5, 14.5, at) * (1.0 - smoothstep(18.0, 21.0, at))
	var total := 0.0
	var next: Dictionary = NEXT[kind]
	for k: String in next: total += lerpf(next[k][0], next[k][1], hot)
	var r := _rng.randf() * total
	for k: String in next:
		kind = k
		r -= lerpf(next[k][0], next[k][1], hot)
		if r <= 0.0: break
	_left = _rng.randf_range(KINDS[kind].long[0], KINDS[kind].long[1])

## For practice, tests and pictures.
func force(k: String) -> void:
	kind = k
	_left = 4.0

## All of it at once, without waiting.
func settle(k: String) -> void:
	force(k)
	for x: String in ["cloud", "rain", "storm"]: now[x] = KINDS[k][x]
	if KINDS[k].rain > 0.0: now.wet = maxf(now.wet, 0.5 + 0.5 * KINDS[k].rain)

func to_dict() -> Dictionary:
	var out := now.duplicate()
	out.merge({"kind": kind, "left": _left, "turn": _turn, "dawn": _dawn, "luck": _rng.state})
	return out

func load_dict(d: Dictionary) -> void:
	for k: String in ["rain", "cloud", "storm", "wet", "warmth", "mist"]: now[k] = LifeState.num(d, k, now[k], 0.0, 1.0)
	if d.get("wind") is Vector2 and d.wind.is_finite(): now.wind = d.wind.limit_length(2.0)
	if d.get("kind") is String and KINDS.has(d.kind): kind = d.kind
	_left = LifeState.num(d, "left", 1.0, 0.0, 12.0)
	_turn = LifeState.num(d, "turn", _turn)
	_dawn = LifeState.num(d, "dawn", _dawn, 0.0, 1.0)
	if d.get("luck") is int: _rng.state = d.luck
