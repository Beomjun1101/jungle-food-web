extends RefCounted
## A bird's feet are at the player's position. The camera follows the path,
## while the body alone banks, pitches up and reaches for the landing site.
var active := false
var hovering := false
var soaring := false
var ground_bird := false
var cruise := 0.0
var bank := 0.0
var pitch := 0.0
var glide := 0.0
var flare := 0.0
var provision := false
var at_nest := false
var _tending := 0.0
var _brake := 0.0
var _launch := 0.0
var _search := 0.0
var _approach := Vector3.INF
var _returning := false

func reset(x) -> void:
	active = x.g.web.species[x.run.group].group == "bird"
	if not active: return
	hovering = x.run.group == "hummingbird"
	soaring = x.run.group in ["harpy", "vulture"]
	ground_bird = x.run.group in ["curassow", "hoatzin"]
	cruise = clampf(2.4 + 4.5 * sqrt(x.body.extent), 3.2, 8.4)
	if soaring: cruise *= 1.22
	if ground_bird: cruise *= 0.68
	bank = 0.0
	pitch = 0.0
	glide = 0.0
	flare = 0.0
	_tending = 0.0
	_brake = 0.0
	_launch = 0.0
	_search = 0.0
	_approach = Vector3.INF
	_returning = false
	at_nest = x._placed
	provision = false
	if x._placed: return
	# A forest-floor bird starts on foot. A flying bird already has its wings out.
	if ground_bird:
		x.p.pos.y = x.g.world.ground(x.p.pos)
		x.lift = 0.0
	else:
		x.body.beast._fold = 0.0
		if not hovering: x.p.vel = x.p.fwd() * cruise * 0.70

func _home(x) -> bool:
	return x._site != null and x._site.attached

func share(x) -> bool:
	if not active or not at_nest or not _home(x) or x._site.stage != "chicks": return false
	if not provision or x.run.energy < 0.14:
		x.tell("Forage before feeding the chicks.")
		return true
	provision = false
	x.run.energy -= 0.10
	x.run.pulse = 0.48
	x.run.wait = 0.85
	_tending = 1.1
	x.tell("You fed the chicks.")
	return true

# Seek only while braking. A branch must be just below the feet, visible,
# close enough to touch and free of other nests and perched adults.
func _find_seat(x, at: Vector3) -> void:
	var w: World = x.g.world
	var radius := clampf(0.9 + x.body.extent, 1.0, 1.85)
	_returning = false
	if _home(x) and at.distance_to(x._site.rim()) < radius * 1.4 and w.clear_view(at, x._site.rim()):
		_approach = x._site.rim()
		_returning = true
		return
	var best := radius * radius
	for tree: Dictionary in w.trees_near(at, 7.0):
		for q: Vector3 in tree.perches:
			var bough: Vector3 = tree.off + q
			var d := bough.distance_squared_to(at)
			if d >= best or bough.y > at.y + 0.18 or bough.y < 0.35: continue
			if not w.clear_view(at, bough): continue
			var taken := false
			for site in w.nests.sites:
				if site.centre().distance_squared_to(bough) < 0.25:
					taken = true
					break
			if taken: continue
			for n: Wildlife.Actor in x.g.wildlife.actors:
				if n.pos.distance_squared_to(bough) < 0.16:
					taken = true
					break
			if taken: continue
			best = d
			_approach = bough

func _settle(x, dt: float) -> bool:
	if _approach == Vector3.INF: return false
	if _returning:
		if not _home(x):
			_approach = Vector3.INF
			return false
		_approach = x._site.rim()
	var p: Player = x.p
	var from := p.pos
	var offset := _approach - from
	if offset.length() > 3.0:
		_approach = Vector3.INF
		return false
	flare = 1.0
	glide = 0.0
	var speed := clampf(offset.length() * 5.2, 0.48, cruise * 0.60)
	p.pos = from.move_toward(_approach, speed * dt)
	p.vel = (p.pos - from) / maxf(dt, 0.001)
	x.lift = maxf(0.06, p.pos.y - x.g.world.ground(p.pos))
	if p.pos.is_equal_approx(_approach):
		x._placed = true
		at_nest = _returning
		p.vel = Vector3.ZERO
		x.lift = 0.0
		_approach = Vector3.INF
		x.tell("Perched.")
	return true

func move(x, dt: float, dir: Vector3, up: float, sprint: bool) -> void:
	var p: Player = x.p
	var w: World = x.g.world
	var before := p.pos
	var steering := not dir.is_zero_approx()
	var radius := clampf(x.body.extent * 0.15, 0.035, 0.25)
	p.crouched = 0.0
	p.swimming = false
	_launch = maxf(0.0, _launch - dt)
	_search -= dt
	if at_nest and _home(x):
		_tending = maxf(0.0, _tending - dt)
		x._site.tend(sin(PI * _tending / 1.1))
	if x._placed:
		if (up < 0.0 or (not steering and up == 0.0)) and (not at_nest or _home(x)):
			if at_nest:
				p.pos = x._site.rim()
				var to: Vector3 = x._site.centre() - p.pos
				x._facing = lerp_angle(x._facing, atan2(-to.x, -to.z), minf(1.0, dt * 4.5))
			p.vel = Vector3.ZERO
			_relax(dt)
			return
		if at_nest and _home(x):
			x._site.tend(0.0)
			if x._site.style == "hollow":
				var outward: Vector3 = x._site.shell.basis.z
				x._facing = atan2(-outward.x, -outward.z)
		x._placed = false
		at_nest = false
		_launch = 0.40
	elif x.lift <= 0.0 and up <= 0.0:
		_relax(dt)
		if steering: x._facing = lerp_angle(x._facing, atan2(-dir.x, -dir.z), minf(1.0, dt * 9.0))
		var to := before + dir * minf(2.6, cruise * (0.49 if sprint else 0.24)) * dt
		var feet := w.walk(before, to, radius, maxf(0.06, radius))
		feet.y = w.ground(feet)
		if feet.y >= 0.0: p.pos = feet
		p.vel = (p.pos - before) / maxf(0.001,dt)
		_distance(x,before)
		return
	elif x.lift <= 0.0:
		_launch = 0.44

	if up > 0.0: _approach = Vector3.INF
	if up < 0.0 and _launch <= 0.0 and _search <= 0.0 and _approach == Vector3.INF:
		_search = 0.10
		_find_seat(x, p.pos)
	if _settle(x, dt):
		bank = move_toward(bank, 0.0, dt * 3.6)
		pitch = move_toward(pitch, 0.23, dt * 2.8)
		_distance(x,before)
		return
	var thrust: bool = steering and sprint and x.run.energy > 0.10
	var coasting := not steering and not hovering and up == 0.0
	var desired: float = atan2(-dir.x, -dir.z) if steering else x._facing
	var delta := angle_difference(x._facing, desired)
	var turn_rate := 6.2 if hovering else (2.25 if soaring else 3.85)
	x._facing = rotate_toward(x._facing, desired, turn_rate * dt)
	var forward := Vector3(-sin(x._facing), 0, -cos(x._facing))
	var speed := cruise * (1.55 if thrust else 1.0)
	if not steering: speed *= 0.0 if hovering else (0.72 if coasting else 0.32)
	if up < 0.0: speed *= 0.50
	if _launch > 0.0: speed = maxf(speed, cruise * 0.48)
	# Large birds glide with a shallow sink rate. Small understory birds
	# lose height faster. Only a hovering species can hold still in mid-air.
	var rise := up * cruise * (0.82 if up < 0.0 else 0.61)
	if coasting: rise = -speed * (0.095 if soaring else (0.31 if ground_bird else 0.19))
	if _launch > 0.0: rise = maxf(rise, cruise * 0.5)
	var vel := Vector3(p.vel.x, 0, p.vel.z).move_toward(forward * speed, cruise * dt * (5.2 if hovering else 3.5))
	vel.y = move_toward(p.vel.y, rise, cruise * dt * 3.1)
	var next := before + vel * dt
	var floor_y := w.ground(next)
	var low := floor_y if floor_y >= 0.0 else maxf(0.04, radius)
	next.y = clampf(next.y, low, maxf(floor_y, 0.0) + 45.0)
	var landing := next.y <= low + 0.001 and floor_y >= 0.0 and up <= 0.0 and _launch <= 0.0
	if landing: next.y = floor_y
	p.pos = w.push_out(next,radius)
	x.lift = 0.0 if landing else maxf(0.04, p.pos.y - maxf(floor_y,0.0))
	p.vel = Vector3.ZERO if landing else (p.pos - before) / maxf(dt,0.001)
	if x.lift > 0.20 and p.pos.distance_squared_to(before) > 0.0000001: x.run.advance("soar",dt)
	_distance(x,before)
	if thrust or up > 0.0: x.run.energy = maxf(0.0, x.run.energy - dt * (0.014 if thrust else 0.005))
	_brake = move_toward(_brake, 1.0 if up < 0.0 else 0.0, dt * 3.0)
	flare = _brake * (1.0 - smoothstep(0.1, 1.3, x.lift))
	var banking := clampf(delta * 0.81, -0.73, 0.73) * smoothstep(0.3, cruise * 0.8, vel.length())
	bank = lerpf(bank, banking if not landing else 0.0, 1.0 - exp(-dt * 6.5))
	pitch = lerpf(pitch, clampf(vel.y / cruise * 0.54 + flare * 0.49, -0.49, 0.47), 1.0 - exp(-dt * 6.0))
	var sailing := not hovering and _launch <= 0.0 and not landing and not thrust and up <= 0.0 and flare < 0.3
	var spread := 1.0 if sailing and (coasting or soaring or up < 0.0) else 0.0
	glide = move_toward(glide, spread, dt * 3.4)

func _relax(dt: float) -> void:
	bank = move_toward(bank, 0.0, dt * 4.0)
	pitch = move_toward(pitch, 0.0, dt * 3.0)
	glide = 0.0
	flare = 0.0
	_brake = 0.0

func _distance(x, before: Vector3) -> void:
	var d := Vector2(x.p.pos.x - before.x, x.p.pos.z - before.z).length()
	x.travel += d
	x.run.advance("roam", d)

func pose(x) -> void:
	if not active: return
	x.body.basis = x.body.basis * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, bank)
	x.body.beast.glide = glide
	x.body.beast.landing = flare
	x.body.beast.look = Vector2(-bank * 0.36, -pitch * 0.65)

# A hollow is on the trunk itself. A camera directly behind a departing
# macaw would occupy the wood. Slide around the trunk until the bird clears it.
func clear_angle(x, off: Vector3) -> Vector3:
	if not _home(x) or x._site.style != "hollow": return off
	var outward: Vector3 = x._site.shell.basis.z
	outward.y = 0.0
	outward = outward.normalized()
	var dist: float = x.p.pos.distance_to(x._site.rim())
	var clearance := maxf(0.65, x.body.extent * 2.15)
	if dist >= clearance or outward.is_zero_approx(): return off
	var flat := Vector3(off.x,0.0,off.z).normalized()
	var angle := outward.signed_angle_to(flat, Vector3.UP)
	var widest := lerpf(0.86, PI, smoothstep(0.04, clearance, dist))
	if absf(angle) <= widest: return off
	return off.rotated(Vector3.UP, clampf(angle, -widest, widest) - angle)
