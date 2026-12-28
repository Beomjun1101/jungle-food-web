class_name Stamina
extends RefCounted
const SPRINT_COST := 0.115
const RECOVERY := 0.085
var value := 1.0
var exhausted := false

func step(dt: float, sprinting: bool) -> void:
	value = clampf(value + (-SPRINT_COST if sprinting else RECOVERY) * dt, 0.0, 1.0)
	if value <= 0.0: exhausted = true
	elif value > 0.3: exhausted = false

func spend(amount: float) -> bool:
	if exhausted or value < amount: return false
	value -= amount
	return true
