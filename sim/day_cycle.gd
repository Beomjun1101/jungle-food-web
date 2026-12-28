class_name DayCycle
extends RefCounted
const DAY_SECONDS := 2400.0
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
