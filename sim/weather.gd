class_name Weather
extends RefCounted
## The weather over the forest. Now and then the weather turns: what comes, for how long, and when,
## is left to chance. The seasons change the odds: a wet half of the year and a dry one, as in the
## real Amazon. Every value moves slowly, so nothing you see or hear jumps. Known by its seed, so
## all players of a world share it.

## share: part of all time over a whole year. season: how much more of it the wettest day brings.
const KINDS := {
	"clear": {"share": 0.60, "season": 0.0, "cloud": 0.10, "rain": 0.0, "storm": 0.0, "wind": 0.45, "mist": 0.0},      # takes what the others leave
	"light rain": {"share": 0.20, "season": 0.6, "cloud": 0.85, "rain": 0.35, "storm": 0.0, "wind": 0.6, "mist": 0.12},
	"heavy rain": {"share": 0.025, "season": 0.9, "cloud": 0.97, "rain": 0.92, "storm": 0.25, "wind": 1.0, "mist": 0.2},
	"windy": {"share": 0.10, "season": -0.5, "cloud": 0.35, "rain": 0.0, "storm": 0.0, "wind": 1.75, "mist": 0.0},
	"overcast": {"share": 0.04, "season": 0.3, "cloud": 0.82, "rain": 0.0, "storm": 0.0, "wind": 0.6, "mist": 0.05},
	"mist": {"share": 0.02, "season": 0.4, "cloud": 0.5, "rain": 0.0, "storm": 0.0, "wind": 0.15, "mist": 1.0},
	"storm": {"share": 0.015, "season": 0.9, "cloud": 1.0, "rain": 1.0, "storm": 1.0, "wind": 1.6, "mist": 0.1},
}
const LONG := [1.2, 7.5]          ## hours one weather lasts: one game hour is 50 seconds
const YEAR := 12.0                ## days in a year of this forest: four hours of play
const SEASONS := ["The water rises", "Wet season", "The water falls", "Dry season"]

## -1 in the middle of the dry season, 1 in the middle of the wet one.
static func wetness_of_year(day: float) -> float: return sin(fposmod(day, YEAR) / YEAR * TAU)
static func season(day: float) -> String: return SEASONS[int(fposmod(day / YEAR + 0.125, 1.0) * 4.0) % 4]

## How likely each weather is at this time of the year. All together 1.
static func odds(day: float) -> Dictionary:
	var out := {}
	var rest := 1.0
	for k: String in KINDS:
		if k == "clear": continue
		out[k] = float(KINDS[k].share) * (1.0 + float(KINDS[k].season) * wetness_of_year(day))
		rest -= out[k]
	out["clear"] = rest
	return out

var now := {"rain": 0.0, "cloud": 0.2, "storm": 0.0, "wet": 0.4, "warmth": 0.5, "mist": 0.0, "wind": Vector2(0.5, 0.2)}
var kind := "clear"
var _left := 3.0                  ## hours until it changes
var _turn := 0.0                  ## where the wind is going
var _steam := 0.0                 ## mist that rises from the wet forest when rain stops
var swell := 0.0                  ## metres that the rain of the last hours has added to the river
var day := 0.0                    ## of the year, with its hours
var _rng := RandomNumberGenerator.new()

## How high the water stands, in metres above its middle height: the slow pulse of the seasons, and rain.
## The low forest goes under in the wet season; creeks shrink to pools in the dry one.
func level() -> float: return 0.42 * wetness_of_year(day) + swell
## Does it rise (1), fall (-1), or neither?
func tendency() -> int:
	var by := 0.42 * TAU / YEAR / 24.0 * cos(day / YEAR * TAU) + _swelling()
	return 0 if absf(by) < 0.002 else signi(roundi(by * 1000.0))
func _swelling() -> float: return now.rain * 0.05 - swell * 0.06

func _init(luck := 1) -> void:
	_rng.seed = hash([luck, "weather"])
	day = _rng.randf() * YEAR
	_change()
	_turn = _rng.randf() * TAU
	now.wind = Vector2.from_angle(_turn) * 0.5
	now.cloud = KINDS[kind].cloud
	now.wet = _rng.randf_range(0.3, 0.55)
	now.mist = 0.0

func step(hours: float, at_hour: float) -> void:
	while hours > 1e-9:
		var h := minf(hours, 0.1)
		hours -= h
		_small(h, at_hour)
		at_hour = fposmod(at_hour + h, 24.0)

func _small(h: float, at: float) -> void:
	day = fposmod(day + h / 24.0, YEAR)
	_left -= h
	if _left <= 0.0: _change()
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
	# while it rains the forest soaks; when the rain stops, a thin mist rises and is gone in some hours
	if k.rain > 0.0: _steam = maxf(_steam, minf(1.0, now.rain * 2.0) * 0.25 + 0.5 * now.rain)
	else: _steam = maxf(0.0, _steam - h * (0.04 + 0.3 * _steam))
	now.mist = move_toward(now.mist, clampf(float(k.mist) + (_steam if now.rain < 0.15 else 0.0), 0.0, 1.0), h * 1.5)
	swell = clampf(swell + h * _swelling(), 0.0, 0.24)
	_turn += _rng.randfn(0.0, 0.25) * sqrt(h)
	now.wind = now.wind.lerp(Vector2.from_angle(_turn) * float(k.wind), minf(1.0, h * 1.5))

func _change() -> void:
	var r := _rng.randf()
	var all := odds(day)
	for k: String in all:
		kind = k
		r -= all[k]
		if r <= 0.0: break
	_left = _rng.randf_range(LONG[0], LONG[1])

## For practice, tests and pictures.
func force(k: String) -> void:
	kind = k
	_left = 4.0

## All of it at once, without waiting.
func settle(k: String) -> void:
	force(k)
	for x: String in ["cloud", "rain", "storm", "mist"]: now[x] = KINDS[k][x]
	if KINDS[k].rain > 0.0: now.wet = maxf(now.wet, 0.5 + 0.5 * KINDS[k].rain)

func to_dict() -> Dictionary:
	var out := now.duplicate()
	out.merge({"kind": kind, "left": _left, "turn": _turn, "steam": _steam, "swell": swell, "day": day, "luck": _rng.state})
	return out

func load_dict(d: Dictionary) -> void:
	for k: String in ["rain", "cloud", "storm", "wet", "warmth", "mist"]: now[k] = LifeState.num(d, k, now[k], 0.0, 1.0)
	if d.get("wind") is Vector2 and d.wind.is_finite(): now.wind = d.wind.limit_length(2.0)
	if d.get("kind") is String and KINDS.has(d.kind): kind = d.kind
	_left = LifeState.num(d, "left", 1.0, 0.0, 12.0)
	_turn = LifeState.num(d, "turn", _turn)
	_steam = LifeState.num(d, "steam", 0.0, 0.0, 1.0)
	swell = LifeState.num(d, "swell", 0.0, 0.0, 0.24)
	day = LifeState.num(d, "day", day, 0.0, YEAR)
	if d.get("luck") is int: _rng.state = d.luck
