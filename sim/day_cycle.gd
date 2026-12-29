class_name DayCycle
extends RefCounted
## One clock for everything: sun, moon, light, weather, animals, plants and quests.

const DAY_SECONDS := 1200.0        ## ten minutes of day and ten minutes of night
const BODY_SECONDS := 2400.0       ## hunger, thirst and growth keep their own, slower time
const PERIODS := [[4.5, "night"], [6.0, "before dawn"], [8.0, "sunrise"], [11.0, "morning"], [14.0, "midday"], [17.0, "afternoon"], [18.5, "sunset"], [20.0, "twilight"], [24.0, "night"]]
var hour: float

func _init(h := 6.5) -> void:
	hour = h

func step(dt: float) -> void:
	hour = fposmod(hour + dt * 24.0 / DAY_SECONDS, 24.0)

## -1 midnight, 0 at the horizon, 1 noon. Near the equator, day and night are nearly equal.
func sun_elevation() -> float:
	return sin((hour - 6.0) / 24.0 * TAU)

## 0 day, 1 deep night.
func darkness() -> float:
	return smoothstep(-0.05, -0.62, sun_elevation())

## Where the sun stands: it rises in the east (+x), passes a little to one side, and sets in the west.
func to_sun() -> Vector3:
	var a := (hour - 6.0) / 12.0 * PI
	return Vector3(cos(a), sin(a), 0.22 + 0.2 * (1.0 - absf(sin(a)))).normalized()

func period() -> String:
	for p: Array in PERIODS: if hour < p[0]: return p[1]
	return "night"
