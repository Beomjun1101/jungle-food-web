class_name AnimalBrain
extends RefCounted
## Decides what one animal does. Each brain has its own random stream and temperament,
## so no two animals of a kind behave the same.

enum {CALM, ALERT, FLEE, STALK, CHARGE}

var state := CALM
var alarm := 0.0
var hunger := 0.3
var body: Dictionary  ## run, walk, boldness, quick, hunter
var _rng := RandomNumberGenerator.new()
var _dir := Vector2.RIGHT
var _timer := 0.0
var _moving := false
var _breath := 1.0
var _zig := 0.0

func _init(brain_seed: int, b: Dictionary) -> void:
	_rng.seed = brain_seed
	body = b
	_dir = Vector2.from_angle(_rng.randf() * TAU)

## signal_in: how strongly the other animal is noticed. toward: direction to it. dist: metres to it.
func step(dt: float, signal_in: float, toward: Vector2, dist := 1e9) -> Dictionary:
	dt = minf(dt, 0.25)
	_timer -= dt
	var notice := signal_in * lerpf(1.35, 0.75, body.boldness)
	alarm = clampf(alarm + (notice * 1.6 - 0.12 if notice > 0.2 else -0.09) * dt, 0.0, 1.0)
	if notice > 0.9: alarm = 1.0
	_breath = clampf(_breath + (-0.11 if state in [FLEE, CHARGE] else 0.07) * dt, 0.0, 1.0)
	if body.hunter and hunger > 0.15: return _hunt(dt, signal_in, toward, dist)
	return _stay_alive(dt, toward)

func _stay_alive(dt: float, toward: Vector2) -> Dictionary:
	match state:
		FLEE:
			if alarm < 0.25: state = ALERT
		_:
			if alarm > 0.8 and not body.hunter: _start_flee(toward)
			elif alarm > 0.25: state = ALERT
			elif alarm < 0.1: state = CALM
	if state == FLEE:
		_zig -= dt
		if _zig <= 0.0:
			_zig = _rng.randf_range(0.25, 0.9)
			_dir = (-toward).rotated(_rng.randf_range(-0.95, 0.95)).normalized() if toward != Vector2.ZERO else _dir.rotated(_rng.randf_range(-0.8, 0.8))
		return {"dir": _dir, "speed": body.run * body.quick * lerpf(0.55, 1.0, _breath)}
	if state == ALERT: return {"dir": toward if toward != Vector2.ZERO else _dir, "speed": 0.0}
	return _wander()

func _start_flee(toward: Vector2) -> void:
	state = FLEE
	_zig = 0.0
	if toward != Vector2.ZERO: _dir = -toward

func _wander() -> Dictionary:
	if _timer <= 0.0:
		_moving = not _moving or _rng.randf() < 0.3          # some steps, a pause to look and smell, and on
		_timer = _rng.randf_range(1.5, 5.0) if _moving else _rng.randf_range(1.0, 4.5)
		if _moving: _dir = _dir.rotated(_rng.randfn(0.0, 0.8))
	return {"dir": _dir, "speed": body.walk * body.quick if _moving else 0.0}

func _hunt(dt: float, signal_in: float, toward: Vector2, dist: float) -> Dictionary:
	var wants := signal_in > 0.12 and toward != Vector2.ZERO
	match state:
		CHARGE:
			if _breath < 0.25 or not wants: state = ALERT; _timer = _rng.randf_range(3.0, 7.0)
		STALK:
			if not wants: state = CALM
			elif dist < 6.5 + 3.0 * body.boldness and _breath > 0.6: state = CHARGE
		_:
			if wants and _breath > 0.5 and (state == CALM or _timer <= 0.0): state = STALK
			elif state != ALERT or _timer <= 0.0: state = CALM
	match state:
		CHARGE:
			_dir = toward
			return {"dir": toward, "speed": body.run * body.quick * lerpf(0.7, 1.0, _breath)}
		STALK:
			_dir = toward
			return {"dir": toward, "speed": body.walk * 1.4}
		ALERT: return {"dir": _dir, "speed": 0.0}
	return _wander()
