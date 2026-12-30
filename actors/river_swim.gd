extends RefCounted
## Expedition swimming. Steering supplies thrust, the local current carries
## the body and the height of the river bed limits the turn into a bank.
var stroke := Vector3.ZERO
var pitch := 0.0
var bank := 0.0
var last_turn := 0.0

func reset() -> void:
	stroke = Vector3.ZERO
	pitch = 0.0
	bank = 0.0
	last_turn = 0.0

func move(x, dt: float, dir: Vector3, up: float, sprint: bool) -> void:
	var p: Player = x.p
	var w: World = x.g.world
	var r = x.run
	p.crouched = 0.0
	var effort := Vector3(dir.x, 0.0 if x._surface else up, dir.z).limit_length()
	var swimming := not effort.is_zero_approx()
	var burst: bool = sprint and swimming and r.energy > 0.1
	var length: float = x.body.extent
	var pace: float = x._stride()
	var target := effort * pace * (1.85 if burst else 1.0)
	var response := 1.0 / (0.075 + minf(0.26,length * 0.11))
	stroke = stroke.lerp(target, 1.0 - exp(-response * dt))
	if stroke.length_squared() < 0.000001: stroke = Vector3.ZERO
	var before := p.pos
	var bed := w.ground(before)
	var flow := w.river.at(before)
	# Stay close to the bed to shelter from the stronger surface current.
	# Microbes are magnified and steer at their own scale.
	var strength := (0.09 + 0.38 * smoothstep(0.04,0.65,before.y - bed))
	if r.style == "drift": strength = 0.0
	var drift := flow.limit_length(pace * 1.1) * strength
	var next := before + (stroke + Vector3(drift.x,0.0,drift.y)) * dt
	var h := w.ground(next)
	var clearance := clampf(length * 0.095,0.06,0.25)
	var min_depth := maxf(0.2,clearance * 1.6)
	# The waterline can recede between strokes. Let a stranded swimmer
	# move downhill even if reaching deep water takes several strokes.
	var limit := maxf(bed, -min_depth)
	if h > -min_depth and h >= bed:
		# Try one component at a time so meeting a bank still lets you turn.
		var along := Vector3(next.x,next.y,before.z)
		var across := Vector3(before.x,next.y,next.z)
		if w.ground(along) < limit: next = along
		elif w.ground(across) < limit: next = across
		else: next = Vector3(before.x,next.y,before.z)
		h = w.ground(next)
	var ceiling := -clampf(x.body.height * 0.54,0.055,0.23)
	next.y = 0.0 if x._surface else clampf(next.y, minf(h + clearance,ceiling), ceiling)
	p.pos = next
	p.vel = (next - before) / maxf(dt,0.00001)
	var desired: float = x._facing
	if dir.length_squared() > 0.0001: desired = atan2(-dir.x,-dir.z)
	last_turn = angle_difference(x._facing,desired)
	x._facing = lerp_angle(x._facing,desired,1.0 - exp(-dt * response * 1.65))
	var tilt := clampf(p.vel.y / pace,-0.52,0.52)
	pitch = lerpf(pitch,tilt,1.0 - exp(-dt * 5.0))
	bank = lerpf(bank,clampf(last_turn * 0.21,-0.27,0.27),1.0 - exp(-dt * 5.0))
	if swimming:
		var d := maxf(0.0, (next - before - Vector3(drift.x,0,drift.y) * dt).dot(effort))
		d = minf(d, (next - before).length())
		x.travel += d
		r.advance("roam",d)
		if d > 0.00001:
			if x._surface: r.advance("skim",dt)
			elif next.y < minf(-0.16,ceiling - 0.04): r.advance("dive",dt)
		if burst: r.energy = maxf(0.0,r.energy - dt * 0.008)
	# Breathing time is scaled to the short game day.
	r.breathe(dt, next.y >= ceiling - 0.035, burst)

func pose(x) -> void:
	if x._surface: return
	x.body.basis = x.body.basis * Basis(Vector3.RIGHT,pitch) * Basis(Vector3.BACK,bank)
