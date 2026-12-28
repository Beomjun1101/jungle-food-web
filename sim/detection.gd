class_name Detection
extends RefCounted
## How strongly one animal notices another, 0..1. Players and NPCs use the same rules.

static func sight(dist: float, light: float, motion: float, cover: float, visible: bool) -> float:
	if not visible: return 0.0
	var near := 1.0 / (1.0 + pow(dist / 9.0, 2.0))
	return clampf(near * lerpf(0.22, 1.0, light) * clampf(motion, 0.05, 2.0) * (1.0 - 0.85 * cover), 0.0, 1.0)

## loudness_m: how far the sound carries.
static func sound(dist: float, loudness_m: float) -> float:
	return clampf(1.0 - dist / loudness_m, 0.0, 1.0) if loudness_m > 0.0 else 0.0

## wind_dot: 1 when the wind blows straight from the source to the nose.
static func scent(dist: float, wind_dot: float) -> float:
	return clampf(wind_dot, 0.0, 1.0) * clampf(1.0 - dist / 24.0, 0.0, 1.0) * 0.6

