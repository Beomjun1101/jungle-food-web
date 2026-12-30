class_name Stamina
extends RefCounted
## The meter and saved lives use a fraction. Costs use the original full
## bar as one unit, so a larger reserve buys more time and more actions.
const Endurance := preload("res://sim/endurance.gd")
const SPRINT_COST := 0.115
const RECOVERY := 0.085
const RESUME := 0.30
var capacity: float
var value := 1.0
var exhausted := false

func _init(web: FoodWeb = null, kind := "") -> void:
	capacity = Endurance.capacity(web, kind) if web != null else Endurance.BASE

func step(dt: float, sprinting: bool, hiding := false) -> void:
	if sprinting or hiding:
		drain(SPRINT_COST * dt)
	else:
		value = minf(1.0, value + RECOVERY * dt / capacity)
		if value > RESUME: exhausted = false

func drain(amount: float) -> void:
	value = maxf(0.0, value - amount / capacity)
	if value <= 0.0: exhausted = true

func can_spend(amount: float) -> bool:
	return not exhausted and value * capacity >= amount

func spend(amount: float) -> bool:
	if not can_spend(amount): return false
	drain(amount)
	return true
