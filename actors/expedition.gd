extends Node3D
## Movement and feeding for bodies without a bespoke skill set. Animals have
## real identities in the food web. Small life draws from the regional pools.
const Run := preload("res://sim/expedition.gd")
const Burrow := preload("res://world/ant_burrow.gd")
const Body := preload("res://actors/expedition_body.gd")
var g: Game
var p: Player
var run: Run
var body: Body
const AntSenses := preload("res://actors/ant_senses.gd")
var _feelers: AntSenses
var _muzzle: OwnFace
var _dart_frog := false
const VIEW := 74.0
var _view := VIEW
var home := Vector3.INF
var _landing := Vector3.ZERO
var burrow: Burrow
var _surface_view := Vector2.ZERO
var _nest_room := -1
const ENTRY_RANGE := 0.18
var _nest_cell := Vector2i.ZERO
var _nest_contents := {}
var _worker_pos := Vector3.ZERO
var _guard_pos := Vector3.ZERO
var _mother_pos := Vector3.ZERO
var warning := INF
var message := ""
var message_time := 0.0
var lift := 0.0
var vertical := 0.0
var travel := 0.0
var _eaten_at := Vector3.INF
var _split_at := Vector3.INF
var _facing := 0.0
var _stick := Vector3.INF
var _bark := {}
var _azimuth := 0.0
var _normal := Vector3.UP
var _support := Vector3.UP
var _site: Variant
var _placed := false
var _flight := preload("res://actors/bird_flight.gd").new()
var _small := false
var _surface := false
var _water := false
var _swim := preload("res://actors/river_swim.gd").new()
var _danger := 0.0
var _invulnerable := 0.0
var _jump_held := false
var _hopping := false
var _track_floor := false
var _zoom := 1.0

func setup(game: Game) -> void:
	g = game
	p = g.player
	run = Run.new(g.web)

func _configure(life: Run, kind: String, saved := {}) -> bool:
	if not TinyShapes.has(kind): return life.start(kind, "", "", saved)
	return life.start(kind, TinyShapes.place_of(kind), TinyShapes.KINDS[kind][0], saved, TinyShapes.size_of(kind))

func _prepare(kind: String) -> String:
	if not _configure(run, kind): return ""
	return "piranha" if run.aquatic() else ("caiman" if run.group in Run.BANK else "frog")

func release() -> void:
	_nest_contents.clear()
	if burrow != null:
		burrow.leave()
		burrow.queue_free()
		burrow = null
		run.inside_nest = false
	if _site != null:
		if _site.attached: _site.tend(0.0)
		_site.owner = 0
		_site = null
	if _muzzle != null:
		_muzzle.hide()
		_muzzle.queue_free()
		_muzzle = null
	if _dart_frog and not p.tongue.is_empty():
		if p.tongue.got: p.tongue.bug.state = ""
		p.tongue = {}
		p.draw_tongue()
	if _feelers != null:
		_feelers.hide()
		_feelers.queue_free()
		_feelers = null
	if is_instance_valid(body):
		body.visible = false
		body.queue_free()
		body = null
	p.body.visible = true
	p.face.visible = true
	g.using_field_body = false

func start(saved := {}) -> void:
	# Remove the scouting body before making the chosen species.
	g._clear()
	g.alive = true
	g.using_field_body = true
	if not g.journal.has(run.kind): g.meet(run.kind)
	p.body.visible = false
	p.face.visible = false
	if saved.is_empty() and run.aquatic(): LifeState._stand(g, Roles.ALL.piranha, false)
	var e := g.eco()
	p.id = -1
	var s: Dictionary = g.web.species[run.group]
	if s.kind == "animal":
		var dice := [e.rng.state, e._kind_rng.state]
		var a := e.add_animal(run.group, true)
		if not saved.is_empty():
			e.rng.state = dice[0]
			e._kind_rng.state = dice[1]
			if saved.get("id") is int and saved.id > 0 and not g.forest.has_animal(saved.id):
				e.take_out(a.id)
				a.id = saved.id
				e.put_in(a)
		a.kind = run.kind
		a.energy = run.energy
		a.health = run.health
		p.id = a.id
	_small = TinyShapes.has(run.kind)
	_surface = _small and TinyShapes.place_of(run.kind) == "top"
	_water = run.aquatic()
	_swim.reset()
	g.wildlife.hunters = g.web.eaten_by(run.group).map(func(l: Dictionary) -> String: return l.eater).filter(func(sp: String) -> bool: return g.web.species[sp].kind == "animal")
	g.wildlife.invite = run.diet.filter(func(sp: String) -> bool: return g.web.species[sp].kind == "animal")
	g.wildlife.appear = Vector2(6, 32) if _small else Vector2(11, 48)
	body = Body.new()
	add_child(body)
	body.build(run.kind)
	_view = VIEW
	_dart_frog = run.kind == Roles.ALL.frog.kind
	# Reuse the original animal's own jaws only for an exact species match.
	# The biome scout (often a frog) must never lend another animal its face.
	if Roles.ALL.has(run.group) and Roles.ALL[run.group].kind == run.kind:
		_view = Roles.ALL[run.group].fov
		if not _dart_frog:
			_muzzle = OwnFace.new()
			p.camera.add_child(_muzzle)
			_muzzle.setup(body.beast, run.group)
	if body.worker != null:
		_feelers = AntSenses.new()
		p.camera.add_child(_feelers)
		_feelers.setup(run.kind)
	if not _small and body.extent < 0.2: g.wildlife.appear = Vector2(7, 34)
	home = Vector3.INF
	_landing = Vector3.ZERO
	_stick = Vector3.INF
	_eaten_at = Vector3.INF
	_split_at = Vector3.INF
	message = ""
	warning = INF
	message_time = 0.0
	lift = 0.0
	travel = 0.0
	vertical = 0.0
	_invulnerable = 6.0
	_danger = 0.0
	_placed = false
	_zoom = 1.0
	_support = Vector3.UP
	p.camera.make_current()
	p.camera.fov = _view
	p.crouched = 0.0
	p.stamina = run.stamina
	_jump_held = false
	_hopping = false
	_track_floor = false
	p.swimming = _water
	p.vel = Vector3.ZERO
	if saved.is_empty(): _spawn()
	else: _resume_motion(saved)
	_leaf_room()
	if g.atmosphere != null: g.atmosphere.see_from(body.eyes().y)
	if not underground():
		_pose(0.0, 0.0)
		_sky()

func _leaf_room() -> void:
	RenderingServer.global_shader_parameter_set("clear_near", clampf(minf(body.extent * 0.22, body.eyes().y * 0.85), 0.00025, 0.35))

func _spawn() -> void:
	p.pitch = -0.05 if _small else -0.12
	if run.style == "fly": lift = 1.5 if _small else 3.0
	if run.style == "colony":
		_nest_contents.clear()
		var n := g.bugs.nest_for(run.kind, p.pos)
		if not n.is_empty() and run.owns_nest(n.kind):
			_set_home(n)
			p.pos = home + _landing
			var way: Vector3 = n.road[-1] - n.road[0]
			p.yaw = atan2(-way.x, -way.z)
			tell("Enter the mound with F.")
		else:
			# Never turn bare ground into a hatch, even on a flooded bank.
			if run.task == "deliver":
				run.task = "roam"
				run.goal = run.walking_goal(body.extent, 3.0)
			tell("Look for your species' worker trail.")
	if run.style == "climb":
		var tree := _trunk(9.0)
		if tree != Vector3.INF:
			_stick = tree
			p.pos = _cling(maxf(0.18, body.extent * 0.65))
			lift = maxf(0.0, p.pos.y - g.world.ground(p.pos))
			p.yaw = atan2(-_normal.x, -_normal.z) + 0.50
	if g.web.species[run.group].group == "bird":
		_site = g.world.nests.claim(run.group, run.kind, p.id, p.pos)
		if _site != null:
			p.pos = _site.rim()
			_placed = true
			lift = 0.0
			var way: Vector3 = _site.shell.basis.z.normalized()
			p.yaw = atan2(-way.x, -way.z)
	if not _placed and _stick == Vector3.INF:
		var floor_y := g.world.ground(p.pos)
		if _water: p.pos.y = 0.0 if _surface else clampf(floor_y * 0.45, floor_y + 0.075, -0.075)
		else: p.pos.y = maxf(floor_y,0.0) + lift
	_facing = p.yaw
	_flight.reset(self)

## LifeState holds world coordinates, the clock and the camera angles. These
## are the parts specific to the current body, relative to the same origin.
func snapshot() -> Dictionary:
	var d := run.snapshot()
	d.merge({"id": p.id, "zoom": _zoom, "facing": _facing, "lift": lift, "vertical": vertical,
		"vel": p.vel, "swimming": p.swimming, "travel": travel, "invulnerable": _invulnerable,
		"eaten_at": _eaten_at, "split_at": _split_at})
	if _stick.is_finite(): d.merge({"stick": _stick, "azimuth": _azimuth})
	if _flight.active:
		d.merge({"provision": _flight.provision, "placed": _placed, "at_nest": _flight.at_nest,
			"bank": _flight.bank, "pitch": _flight.pitch, "glide": _flight.glide, "flare": _flight.flare})
		if _site != null and _site.attached: d["rim"] = _site.rim()
	elif _water:
		d.merge({"stroke": _swim.stroke, "bank": _swim.bank, "pitch": _swim.pitch})
		if run.style == "drift": d["buds"] = body.offspring.map(func(b: Node3D) -> Vector3: return b.global_position)
	elif run.style == "colony":
		var homes := _nest_contents.duplicate(true)
		if underground():
			homes[_nest_cell] = _stock()
			d["burrow"] = {"cell": _nest_cell, "pos": burrow.pos, "worker": _worker_pos,
				"guard": _guard_pos, "mother": _mother_pos, "surface": _surface_view, "ration": burrow.ration}
		d.merge({"homes": homes, "home": home, "settled": g.bugs.colonies._settled.duplicate(true)})
	return d

func restore(d: Dictionary) -> bool:
	if not d.get("kind") is String or not Run.playable(g.web, d.kind): return false
	var id: String = d.kind
	var saved := Run.new(g.web, 0)
	if not _configure(saved, id, d): return false
	if saved.health <= 0.0: return false
	if is_instance_valid(body): release()
	run = saved
	start(d)
	return true

static func _flag(d: Dictionary, k: String) -> bool:
	return d.get(k) is bool and d[k]

static func _point(d: Dictionary, k: String, fallback := Vector3.INF) -> Vector3:
	return d[k] if d.get(k) is Vector3 and d[k].is_finite() else fallback

func _resume_motion(d: Dictionary) -> void:
	var at := p.pos
	_flight.reset(self)
	p.pos = at
	zoom(LifeState.num(d,"zoom",1.0))
	p.vel = _point(d,"vel",Vector3.ZERO).limit_length(40.0)
	p.swimming = _water or (run.style == "walk" and _flag(d,"swimming"))
	lift = LifeState.num(d,"lift",0.0,0.0,45.0)
	vertical = LifeState.num(d,"vertical",0.0,-40.0,5.0)
	travel = LifeState.num(d,"travel",0.0,0.0)
	_facing = LifeState.num(d,"facing",p.yaw)
	_eaten_at = _point(d,"eaten_at")
	_split_at = _point(d,"split_at")
	_invulnerable = LifeState.num(d,"invulnerable",0.0,0.0,6.0)
	if _flight.active:
		var rim := _point(d,"rim")
		if rim.is_finite():
			_site = g.world.nests.claim(run.group,run.kind,p.id,rim)
		_flight.provision = _flag(d,"provision")
		_flight.at_nest = _flag(d,"at_nest") and _site != null and _site.rim().distance_to(at) < 0.1
		_placed = _flag(d,"placed") and (not _flag(d,"at_nest") or _flight.at_nest)
		if not _placed and p.pos.y > g.world.ground(p.pos) + 0.1: lift = maxf(lift,0.04)
		_flight.bank = LifeState.num(d,"bank",0.0,-0.73,0.73)
		_flight.pitch = LifeState.num(d,"pitch",0.0,-0.49,0.47)
		_flight.glide = LifeState.num(d,"glide",0.0,0.0,1.0)
		_flight.flare = LifeState.num(d,"flare",0.0,0.0,1.0)
	elif _water:
		_swim.stroke = _point(d,"stroke",Vector3.ZERO).limit_length(_stride() * 1.85)
		_swim.bank = LifeState.num(d,"bank",0.0,-0.27,0.27)
		_swim.pitch = LifeState.num(d,"pitch",0.0,-0.52,0.52)
		if run.style == "drift":
			for bud: Variant in LifeState.list(d, "buds").slice(0,6):
				if bud is Vector3 and bud.is_finite(): body.bud(bud)
	elif run.style == "climb" and _point(d,"stick").is_finite():
		var tree := _trunk(2.0, d.stick)
		if tree.is_finite():
			_stick = tree
			_azimuth = LifeState.num(d,"azimuth",_azimuth)
			_cling(at.y - tree.y) # recover the surface normal without moving the feet
	elif run.style == "colony":
		_resume_colony(d)

func _stock() -> Dictionary:
	return {"stores": burrow.stores, "visits": burrow.visits, "eggs": burrow.eggs,
		"guard_until": run.elapsed + run.patrol, "lay_after": run.elapsed + run.nest_wait}

static func _tunnel_pos(d: Dictionary, key: String, fallback: Vector3) -> Vector3:
	var at := _point(d,key,fallback)
	return Burrow.ground(at.x, clampf(-at.z, 0.075, Burrow.END - 0.1))

func _resume_colony(d: Dictionary) -> void:
	_nest_contents.clear()
	var homes := LifeState.part(d,"homes")
	for cell: Variant in homes:
		if not cell is Vector2i or not homes[cell] is Dictionary: continue
		var stock: Dictionary = homes[cell]
		_nest_contents[cell] = {"stores": int(LifeState.num(stock,"stores",0,0,1000000)),
			"visits": int(LifeState.num(stock,"visits",0,0,1000000)), "eggs": int(LifeState.num(stock,"eggs",0,0,1000000)),
			"guard_until": LifeState.num(stock,"guard_until",0,0,run.elapsed + 12.0),
			"lay_after": LifeState.num(stock,"lay_after",0,0,run.elapsed + 15.0)}
	g.bugs.colonies.restore_sites(g.world, run.kind, LifeState.part(d,"settled"))
	home = _point(d,"home")
	var room := LifeState.part(d,"burrow")
	var n := _entrance()
	if room.get("cell") is Vector2i and not n.is_empty() and room.cell == n.cell and run.owns_nest(n.kind):
		var yaw := p.yaw
		var pitch := p.pitch
		var facing := _facing
		_enter_nest(n)
		if underground():
			p.yaw = yaw
			p.pitch = pitch
			_facing = facing
			if room.get("surface") is Vector2 and room.surface.is_finite(): _surface_view = room.surface
			_worker_pos = _tunnel_pos(room,"worker",_worker_pos)
			_guard_pos = _tunnel_pos(room,"guard",_guard_pos)
			_mother_pos = _tunnel_pos(room,"mother",_mother_pos)
			burrow.pos = _tunnel_pos(room,"pos",burrow.pos)
			burrow.ration = run.caste == "worker" and not run.carrying and _flag(room,"ration")
			_walk_nest(0.0,Vector2.ZERO,false)
			message = ""
			return
	# A flooded, raided or foreign mound is never a legal spawn underground.
	if run.caste == Run.mother(run.kind): run.caste = "worker"


func tell(line: String) -> void:
	message = line
	message_time = 2.0

func zoom(factor: float) -> void:
	_zoom = clampf(_zoom * factor, 0.58, 1.3)
	p.camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(_view * 0.5)) * _zoom))

func _trunk(radius: float, saved := Vector3.INF) -> Vector3:
	var best := Vector3.INF
	for tree: Dictionary in g.world.trees_near(p.pos, radius + 1.5):
		if saved.is_finite() and tree.at.distance_to(saved) > 0.02: continue
		if tree.r < 0.08 or tree.tree.tree.rings.is_empty() or tree.tree.tree.height * tree.tree.s < 4.5: continue
		var to: Vector3 = p.pos - tree.at
		to.y = 0.0
		var d: float = to.length() - tree.r
		if d >= radius or to.is_zero_approx() or tree.at.y < 0.0: continue
		best = tree.at
		_bark = tree.tree
		_azimuth = atan2(to.z,to.x)
		radius = d
	return best

func _cling(h: float) -> Vector3:
	var limit: float = minf(6.0, _bark.tree.height * _bark.s * 0.76)
	var surface := g.world.bark_at(_bark, _azimuth, clampf(h,minf(0.15, body.extent * 0.6),limit))
	_normal = surface.basis.z.normalized()
	# Sink the feet towards the bark only horizontally. Reapplying the
	# normal's vertical component each frame would change the climb speed.
	var feet: Vector3 = _stick + (surface.origin - _bark.at)
	return feet - Vector3(_normal.x, 0.0, _normal.z) * minf(body.extent * 0.025,0.02)

func _stride() -> float:
	if run.style == "drift": return 0.22
	if _small:
		if run.style in ["fly","swim"]: return clampf(body.extent * (9.0 if run.style == "fly" else 3.2), 0.18, 1.7)
		# About five body lengths per second for a worker, easing into the
		# usual longer stride as body length increases. Distances are metres.
		return minf(body.extent * 5.15, clampf(body.extent * 3.2, 0.18, 1.7))
	return clampf(1.9 * pow(body.extent, 0.48), 0.37, 3.8) * (1.9 if run.style == "fly" else (0.36 if run.group == "sloth" else 1.0))

func _radius() -> float:
	return minf(body.extent * 0.14, 0.4)

func _move(dt: float, axes: Vector2, up: float, sprint: bool) -> void:
	var dir := (p.fwd() * axes.y + p.fwd().cross(Vector3.UP) * axes.x).limit_length()
	var hiding := up < 0.0 and run.style in ["walk", "colony"] and not sprint and not run.stamina.exhausted
	var moving := not dir.is_zero_approx() or (not _surface and up != 0.0 and run.style in ["swim", "drift", "climb", "fly"] and not _flight.active)
	sprint = sprint and moving and run.energy > 0.1 and not run.stamina.exhausted
	run.stamina.step(dt, sprint, hiding)
	if run.stamina.exhausted:
		sprint = false
		hiding = false
	if _water:
		_swim.move(self, dt, dir, up, sprint)
		return
	if _flight.active:
		_flight.move(self, dt, dir, up, sprint)
		return
	var jump := up > 0.0 and not _jump_held
	_jump_held = up > 0.0
	p.crouched = 1.0 if hiding else 0.0
	var speed := _stride() * (1.0 - 0.65 * p.crouched) * (1.93 if sprint and run.energy > 0.1 else 1.0)
	if sprint and not dir.is_zero_approx(): run.energy = maxf(0,run.energy - dt * 0.008)
	var w := g.world
	var old := p.pos
	if dir.length() > 0.01: _facing = lerp_angle(_facing, atan2(-dir.x,-dir.z), minf(1.0, dt * 12.0))
	var next := old + dir * speed * dt
	var rad := _radius()
	if run.style == "fly":
		next = w.push_out(next,rad)
		var floor_y := maxf(0.0,w.ground(next))
		next.y = clampf(old.y + up * speed * dt, floor_y, floor_y + 45.0)
		lift = next.y - floor_y
		if lift > 0.2 and not next.is_equal_approx(old): run.advance("soar",dt)
	elif run.style == "climb" and up != 0.0:
		if _stick == Vector3.INF: _stick = _trunk(minf(1.6, body.extent * 1.5))
		if _stick != Vector3.INF:
			next = _cling(old.y - _stick.y + up * (speed if _small else maxf(speed, 0.55)) * dt)
			lift = maxf(0.0, next.y - w.ground(next))
			run.advance("climb",maxf(0.0, next.y - old.y))
		else:
			next = old
			tell("Move closer to a trunk.")
	elif _stick == Vector3.INF or not dir.is_zero_approx():
		if _stick != Vector3.INF: lift = maxf(0.0, old.y - w.ground(old))
		_stick = Vector3.INF
		next = w.walk(old, next, rad, body.extent * 0.48 + lift)
		var floor_y := maxf(w.ground(next), -rad)
		if floor_y < 0.0 and run.group not in Run.BANK and not g.web.has_trait(run.group,"swims"): next = old
		floor_y = maxf(w.ground(next), -rad)
		var gravity := minf(9.81, body.extent * 160.0)
		if lift == 0.0 and vertical == 0.0 and not p.swimming:
			_hopping = false
			if jump: vertical = minf(clampf(speed * 1.55, 0.74, 4.8), sqrt(1.2 * gravity * body.extent))
			elif up == 0.0 and not dir.is_zero_approx() and body.beast != null and body.beast.plan == AnimalBody.Plan.HOPPER:
				_hopping = true
				vertical = clampf(sqrt(body.extent * 9.81 * (1.5 if sprint else 0.64)),0.55,1.55)
		# Resolve contact in scalar precision. Rounding into a Vector3 first
		# can turn a grounded ant into an airborne one every other frame.
		var altitude := (old.y if lift > 0.0 or vertical > 0.0 else floor_y) + (vertical - dt * gravity * 0.5) * dt
		lift = maxf(0.0, altitude - floor_y)
		next.y = floor_y + lift
		vertical = vertical - dt * gravity if lift > 0.0 else 0.0
		p.swimming = floor_y < -0.01
	p.pos = next
	p.vel = (next - old) / maxf(0.00001,dt)
	var d := Vector2(next.x - old.x, next.z - old.z).length()
	travel += d
	run.advance("roam",d)

func _pose(dt: float, speed: float) -> void:
	body.position = p.pos
	body.basis = Basis(Vector3.UP, _facing)
	if _stick != Vector3.INF: body.basis = Basis.looking_at(Vector3.UP, _normal)
	var on_ground := _stick == Vector3.INF and lift <= 0.0 and not p.swimming and not _placed
	if on_ground:
		var n := g.world.slope(p.pos,clampf(body.extent * 0.28,0.02,0.75))
		if n.y < 0.67: n = Vector3.UP.slerp(n,0.53)
		_support = _support.slerp(n,1.0 if dt == 0 else 1.0 - exp(-15.0 * dt))
		body.basis = Basis(Quaternion(Vector3.UP,_support.normalized())) * body.basis
	if body.beast != null:
		if on_ground: body.beast.feel_at(g.world,dt,body.transform)
		else: body.beast.forget_ground(dt)
	_flight.pose(self)
	if _water: _swim.pose(self)
	body.pose(run,dt,speed,lift,p.swimming)
	if body.beast != null: body.beast.crouch = maxf(body.beast.crouch, p.crouched * 0.8)
	_look_from_eyes(on_ground, dt)
	if _muzzle != null:
		var bite := sin(PI * clampf(run.pulse / 0.36, 0.0, 1.0))
		body.beast.feed = bite
		_muzzle.pose(bite, smoothstep(0.0, 0.9, bite), p.camera.fov)
	if _dart_frog and not p.tongue.is_empty():
		p._lap(dt, _swallow)
		p.draw_tongue()
	_ant_view(dt, speed)

func _ant_view(dt: float, speed: float) -> void:
	if _feelers == null: return
	var cargo := ""
	if run.carrying: cargo = "leaf" if run.kind.begins_with("atta_") else "ration"
	elif underground() and burrow.ration: cargo = "ration"
	_feelers.update(run.caste, cargo, Burrow.LAYER if underground() else 1,
		dt, clampf(speed / _stride(), 0, 1), clampf(run.pulse * 3.0, 0, 1))

## Sight stays at the head. Turning, backing up, banking and zooming never
## orbit the animal, and looking down cannot drive the lens into its feet.
func _look_from_eyes(on_ground: bool, dt: float) -> void:
	var anchor := body.eyes()
	var height := maxf(anchor.y * (1.0 - 0.36 * p.crouched), 0.00016)
	var near := clampf(height * 0.12, 0.000065, 0.03)
	var forward := p.fwd() * -anchor.z
	var eye := p.pos + forward + Vector3.UP * height
	var water := _water and not _surface
	if _stick != Vector3.INF:
		eye = p.pos + _normal * (height + minf(body.extent * 0.025, 0.02)) - Vector3.UP * anchor.z
	elif _placed and _site != null and _site.style == "hollow":
		# The body is perched on the lip. Turning back looks into the cavity.
		var outward: Vector3 = _site.shell.basis.z.normalized()
		eye -= outward * minf(0.0, forward.dot(outward))
	elif water:
		# Swimming positions refer to the middle of the body, not the feet.
		eye.y = p.pos.y + anchor.y - (body.beast.stand if body.beast != null else 0.0)
		for i in 6:
			if g.world.ground(eye) + near * 2.0 < -0.035: break
			eye = eye.lerp(p.pos, 0.5)
	elif on_ground and not _small:
		# Pull the head in toward the shoulders at a solid trunk.
		var clear := g.world.push_out(eye, near * 2.0)
		var along := clear - p.pos
		along.y = 0.0
		if along.length_squared() < forward.length_squared(): eye = clear
	var floor_y := g.world.ground(eye)
	var walking := on_ground or (_hopping and not p.swimming and _stick == Vector3.INF)
	if water:
		eye.y = clampf(eye.y, minf(floor_y + near * 2.0, -0.035), -0.035)
	elif walking:
		# Follow the ground at the head. On a slope the tail of a worm
		# can be many eye heights above its head. Keep jumps player-driven.
		var motion := Player.gait_motion(body.extent)
		eye.y = floor_y + height
		if _hopping and not p.calm: eye.y += lift * 0.10 * motion
		if _track_floor and dt > 0.0:
			# Absorb small variations without floating over drops or burying
			# the camera. Time-based smoothing gives the same response at any FPS.
			var rate := (4.5 if p.calm else 6.5) + 16.0 * motion
			var lag := clampf(p.camera.position.y - eye.y, -height * 0.22, height * 0.22)
			eye.y += lag * exp(-rate * dt)
	else:
		eye.y = maxf(eye.y, floor_y + near * 2.0)
		if not _water and not p.swimming: eye.y = maxf(eye.y, near * 2.0)
	_track_floor = walking
	if not is_equal_approx(p.camera.near, near): p.camera.near = near
	p.camera.position = eye
	p.camera.rotation = Vector3(p.pitch, p.yaw, 0.0)
	RenderingServer.global_shader_parameter_set("own_eye", Vector4(eye.x, eye.y, eye.z, clampf(eye.y - floor_y, 0.00016, 1.0)))

func _sky() -> void:
	if g.atmosphere != null:
		g.atmosphere.apply(g.cycle, g.forest.weather, 0.78, p.camera.position.y < 0.0, 1.0)

func _collect(food: String, kind := "", amount := 0.28) -> bool:
	var e := g.eco()
	if not e.pools.has(food) or e.pools[food] < 0.0001: return false
	var grams := minf(e.pools[food], clampf(body.extent * body.extent * 0.013,0.00004,0.15))
	e.pools[food] -= grams
	e._add_flow(run.group, food, grams)
	# Prefer a real individual. For a biomass meal, draw from this region's mix.
	if kind == "" and e.mix.has(food): kind = e._pick_kind(food)
	if kind != "": g.meet(kind, true)
	_nourish(amount)
	return true

func _nourish(amount: float) -> void:
	if _flight.active and not _flight.at_nest: _flight.provision = true
	run.energy = minf(1.0, run.energy + amount)
	run.health = minf(1.0, run.health + 0.10)
	run.pulse = 0.36
	run.wait = 0.8
	run.advance("feed")
	_eaten_at = p.pos
	tell("Meal found.")

func _small_meal() -> bool:
	var radius := minf(body.extent * 1.6, 2.8)
	for b: Dictionary in g.bugs.all:
		if b.group not in run.diet or b.state != "" or p.pos.distance_to(b.p) > radius: continue
		if _collect(b.group, b.kind):
			g.bugs.take(b)
			return true
	for b: Dictionary in g.smalls.all:
		if b.group not in run.diet or p.pos.distance_to(b.p) > radius: continue
		if _collect(b.group, b.kind):
			g.smalls.take(b)
			return true
	if "smallfish" in run.diet:
		var fish := g.shoals.within(p.pos, p.fwd(),radius)
		if not fish.is_empty() and _collect("smallfish", fish.school.kind):
			g.shoals.take(fish)
			return true
	return false

func _bites() -> bool:
	return (run.group == "flies" and run.kind != "ornidia_obesa") or g.web.has_trait(run.group, "parasite")

func _hunt() -> bool:
	var bite := _bites()
	if p.id < 0 and not bite: return false
	var target: Wildlife.Actor
	var reach := minf(body.extent * 1.2, 3.2)
	for n: Wildlife.Actor in g.wildlife.actors:
		if n.a.species not in run.diet: continue
		var delta := n.pos - p.pos
		var d := delta.length() - 0.38 * n.body.length
		if d > reach or (d > 0.25 and delta.dot(p.fwd()) < 0): continue
		if p.id > 0 and not n.eco.may_eat(p.animal(), n.a): continue
		if not g.world.clear_way(p.pos + Vector3.UP * body.height * 0.4, n.pos + Vector3.UP * n.body.length * 0.24): continue
		target = n
		reach = d
	if target == null: return false
	if bite:
		target.a.energy = maxf(0, target.a.energy - 0.03)
		g.meet(target.a.kind, true)
		_nourish(0.32)
	elif target.eco.kill(target.id, run.group):
		g.wildlife.struck(target)
		g.wildlife.carcasses[-1]["own"] = true
		g.meet(target.a.kind)
		run.pulse = 0.34
		run.wait = 0.34
		tell("You caught: %s" % target.kind.name)
		if target.kind.get("toxic",false) and not g.web.has_trait(run.group,"toxin_resistant"):
			run.health = maxf(0, run.health - 0.28)
	else: return false
	run.advance("hunt")
	return true

func _eat_carcass(c: Dictionary) -> void:
	var bite := minf(c.kg, clampf(body.extent * 0.16,0.0001,1.8))
	c.kg -= bite
	c.eco.pools.carrion = maxf(0.0, c.eco.pools.carrion - bite)
	c.eco._add_flow(run.group, "carrion", bite)
	if not c.get("counted",false):
		g.meet(c.kind, true)
		c["counted"] = true
	_nourish(0.4)

func feed() -> void:
	if run.health <= 0.0 or run.wait > 0.0: return
	if _flight.share(self): return
	if run.style == "drift":
		if _eaten_at != Vector3.INF and p.pos.distance_to(_eaten_at) < maxf(0.02, body.extent * 2.0):
			tell("Swim to a new spot.")
			return
		if not _collect("riverbed"): return
		run.advance("absorb")
		tell("Nutrients absorbed.")
		return
	if run.style == "colony":
		if underground():
			_tend_nest()
			return
		var nearby := _entrance()
		if not nearby.is_empty() or run.carrying:
			_enter_nest(nearby)
			return
		if run.caste != "worker":
			tell("Return to the nest and switch to a worker.")
			return
		if p.pos.distance_to(home) < 0.30:
			tell("Follow the workers away from the entrance.")
			return
		if _collect("litter"):
			run.carrying = true
			tell("Follow the trail back to the entrance.")
		return
	for c: Dictionary in g.wildlife.carcasses:
		if not (c.species in run.diet or "carrion" in run.diet) or not Wildlife.meat(c): continue
		if p.pos.distance_to(c.pos) < body.extent + minf(0.75, c.body.length * 0.38):
			_eat_carcass(c)
			return
	if _small_meal(): return
	if _eaten_at != Vector3.INF and p.pos.distance_to(_eaten_at) < minf(2.0, body.extent * 1.2):
		tell("Try another patch.")
		return
	if run.style == "fly" and lift > 1.5 and (_flight.active or p.pos.y < g.world.ground(p.pos) + 4.0):
		tell("Land or forage among the branches.")
		return
	# Small foods and foliage are normally a local biomass share, not an individual.
	for food: String in run.pools:
		if g.eco().biomass(food) < 0.01: continue
		if not _water and p.pos.y > 0.25 and food in ["plankton","smallfish","riverbed","waterplants","aquatic","algae","prawns","crabs","snails"]: continue
		if _collect(food): return
	# A bite-sized animal or a blood meal can go straight into the mouth.
	# Large prey must already have been brought down with a strike.
	if _bites() and _hunt(): return
	tell("Approach prey and strike.")

func _swallow(bug: Dictionary) -> void:
	if _collect(bug.group, bug.kind):
		g.bugs.take(bug)
		g.made_sound.emit("gulp")
	else:
		bug.state = ""
		bug.p.y = g.world.ground(bug.p)

func attack() -> void:
	if underground(): return
	if run.health <= 0.0 or run.wait > 0.0: return
	if run.style == "drift":
		feed()
		return
	if _dart_frog:
		p._flick(run.diet)
		run.wait = Player.TONGUE[4]
		return
	if _hunt() or _small_meal(): return
	run.pulse = 0.34
	run.wait = 0.45
	var defended := false
	for n: Wildlife.Actor in g.wildlife.actors:
		if n.a.species in g.wildlife.hunters and n.pos.distance_to(p.pos) < body.extent * 1.2 + minf(1.5, n.body.length * 0.38):
			n.cool = maxf(n.cool, 2.0)
			n.hunting = false
			n.other = null
			defended = true
	if not defended: tell("Move closer or forage with E.")

func special() -> void:
	if underground(): return
	if run.health <= 0.0 or run.cd > 0.0: return
	if run.style == "drift":
		if _split_at != Vector3.INF and p.pos.distance_to(_split_at) < maxf(0.02, body.extent * 2.0):
			tell("Swim to a new spot.")
			return
		if run.energy < 0.3:
			tell("Absorb nutrients first.")
			return
		var at := p.pos + p.fwd() * body.extent * 1.8
		for sprout: Node3D in body.offspring:
			if at.distance_to(sprout.global_position) < body.extent * 0.18:
				tell("Choose a new spot.")
				return
		body.bud(at)
		run.energy -= 0.28
		run.cd = 1.4
		_split_at = p.pos
		run.advance("split")
		var eco := g.eco()
		eco.pools[run.group] = minf(eco.capacity[run.group],eco.pools[run.group] + 0.01)
		tell("New growth established.")
		return
	run.shielding = 3.0
	run.cd = 12.0
	run.energy = maxf(0.0,run.energy - 0.04)
	tell("Defence active.")

func hit(force: float) -> void:
	if underground(): return
	if _invulnerable > 0.0: return
	if run.patrol > 0.0 and p.pos.distance_to(home) < 0.85: force *= 0.5
	run.health = maxf(0.0,run.health - minf(0.34,force) * (0.20 if run.shielding > 0.0 else 1.0))
	_invulnerable = 1.45

func step(dt: float, axes: Vector2, up: float, sprint: bool) -> void:
	if run.health <= 0.0: return
	dt = minf(dt,0.12)
	message_time = maxf(0.0,message_time - dt)
	if message_time <= 0.0: message = ""
	run.tick(dt)
	_invulnerable = maxf(0.0,_invulnerable - dt)
	p._clock += dt
	var old := p.pos
	if not underground(): _move(dt,axes,up,sprint)
	var speed := old.distance_to(p.pos) / maxf(0.001, dt)
	var shift := g.world.recentre(p.pos)
	if shift != Vector3.ZERO:
		g.wildlife.shift(shift)
		g.bugs.shift(shift)
		g.smalls.shift(shift)
		g.shoals.shift(shift)
		p.pos += shift
		if home != Vector3.INF: home += shift
		if _stick != Vector3.INF: _stick += shift
		if _eaten_at != Vector3.INF: _eaten_at += shift
		if _split_at != Vector3.INF: _split_at += shift
	g.world.focus(p.pos)
	g.world.river.step(dt,p.pos,g.forest.weather)
	g.cycle.step(dt)
	var hours := dt * 24.0 / DayCycle.DAY_SECONDS
	g.lived += hours
	g.forest.work(g.world.global_xz(p.pos), hours)
	g._thunder(dt)
	var tide := g.world.tide
	g._water_moves()
	var rise := g.world.tide - tide
	if rise != 0.0:
		if home != Vector3.INF: home.y -= rise
		if _stick != Vector3.INF: _stick.y -= rise
	for child: Node3D in body.offspring:
		if shift != Vector3.ZERO: child.position += shift
	if underground(): _walk_nest(dt, axes, sprint)
	else: _pose(dt,speed)
	if p.id > 0:
		var e := g.eco_of(p.id)
		if e.animals.has(p.id):
			e.animals[p.id].energy = run.energy
			e.animals[p.id].health = run.health
	var w := g.wildlife
	# Where the food web tracks a pool instead of individual weights,
	# estimate a light body from its envelope for predator contact only.
	var fallback_kg := body.extent * body.height * body.height * 60.0 if _small else 0.005
	w.hour = g.cycle.hour
	w.light = 1.0 - g.cycle.darkness() * 0.9
	w.player = {"on":not underground(),"id":p.id,"species":run.group,"pos":p.pos,"speed":speed,"crouch":p.crouched,
		"cover":0.8 if run.shielding > 0.0 else 0.1 + 0.55 * p.crouched,"eye":body.height * 0.6,"length":body.extent,
		"loud":1.0,"mass":maxf(1e-10,g.web.kinds[run.kind].get("kg",fallback_kg))}
	w.step(dt,p.pos,p.fwd())
	var wakes := w.wakes(p.pos)
	if p.swimming and body.beast != null and not underground():
		var wake := River.wake(g.world,p.pos,_facing,Vector2(p.vel.x,p.vel.z),body.beast)
		if not wake.is_empty(): wakes.append(wake)
	g.world.river.part(wakes)
	_danger -= dt
	if _danger <= 0.0 and not underground():
		_danger = 0.15
		warning = INF
		var near := 18.0
		for n: Wildlife.Actor in w.actors:
			if n.a.species not in w.hunters or n.asleep: continue
			var to := n.pos - p.pos
			if to.length() < near:
				near = to.length()
				warning = atan2(to.dot(p.fwd().cross(Vector3.UP)),to.dot(p.fwd()))
	g.bugs.step(dt)
	g.smalls.step(dt)
	g.shoals.step(dt)
	if not underground():
		g._notice(dt)
		_sky()

func underground() -> bool:
	return run != null and run.inside_nest

func _set_home(n: Dictionary) -> void:
	home = n.p
	# Leave on the same trail, clear of the lip of the shaft.
	_landing = n.road[mini(3, n.road.size() - 1)]

func _entrance() -> Dictionary:
	# The closest actual entrance matters. A remembered home coordinate is
	# not evidence of an accessible mound, even after a shift or a flood.
	if run.style != "colony" or run.group != "ants" or underground(): return {}
	var n := g.bugs.nearest_nest(p.pos, ENTRY_RANGE + 0.0001)
	if not n.is_empty() and p.pos.distance_to(n.p) <= ENTRY_RANGE: return n
	return {}

func _enter_nest(n: Dictionary) -> void:
	if run.health <= 0.0 or underground() or run.style != "colony" or run.group != "ants": return
	if n.is_empty() or p.pos.distance_to(n.p) > ENTRY_RANGE:
		tell("Follow the workers back to the mound.")
		return
	if not run.owns_nest(n.kind):
		tell("Another species lives here.")
		return
	if not g.bugs.nest_open(n, run.kind): return
	_set_home(n)
	if burrow != null and (_nest_cell != n.cell or burrow.kind != n.kind):
		burrow.queue_free()
		burrow = null
	_nest_cell = n.cell
	if burrow == null:
		burrow = Burrow.new()
		add_child(burrow)
		burrow.build(n.kind)
		var stock: Dictionary = _nest_contents.get(n.cell, {})
		burrow.stores = stock.get("stores", 1)
		burrow.visits = stock.get("visits", 0)
		burrow.eggs = stock.get("eggs", 0)
		run.patrol = maxf(0.0, stock.get("guard_until", 0.0) - run.elapsed)
		run.nest_wait = maxf(0.0, stock.get("lay_after", 0.0) - run.elapsed)
	_surface_view = Vector2(p.yaw, p.pitch)
	p.yaw = 0.0
	p.pitch = -0.27
	p.crouched = 0.0
	_facing = 0.0
	p.vel = Vector3.ZERO
	lift = 0.0
	vertical = 0.0
	warning = INF
	run.inside_nest = true
	burrow.position = home + Vector3.DOWN * 0.25
	burrow.enter(p.camera, body.worker, g.atmosphere.sun if g.atmosphere != null else null)
	_worker_pos = burrow.pos
	_guard_pos = Burrow.ground(-0.032, Burrow.FRONT + 0.06)
	_mother_pos = Burrow.ground(Burrow._centre(Burrow.BROOD), Burrow.BROOD)
	burrow.set_caste(run.caste)
	_nest_room = Burrow.Room.SHAFT
	_walk_nest(0.0, Vector2.ZERO, false)
	tell("Follow the tunnel to the food chamber." if run.caste == "worker" else "Press E to call the guards.")

func nest_action() -> void:
	if run.style != "colony" or run.group != "ants" or run.health <= 0.0: return
	if not underground():
		_enter_nest(_entrance())
		return
	if run.caste == Run.mother(run.kind):
		tell("Press G to return to the worker.")
		return
	if burrow.room() != Burrow.Room.SHAFT:
		p.yaw = PI
		p.pitch = 0.22
		tell("Walk toward the light to leave.")
		return
	# A nurse leaves unused portions in the pantry before going out to forage.
	if burrow.ration:
		burrow.stores += 1
		burrow.ration = false
	_nest_contents[_nest_cell] = _stock()
	burrow.leave()
	run.inside_nest = false
	p.pos = home + _landing
	p.pos.y = g.world.ground(p.pos)
	p.yaw = _surface_view.x
	p.pitch = _surface_view.y
	_facing = p.yaw
	_invulnerable = 1.0
	message = ""
	_leaf_room()
	_pose(0.0,0.0)
	_sky()

func _walk_nest(dt: float, axes: Vector2, sprint: bool) -> void:
	# The forest continues to tick at the mound. Keeping the logical player
	# there prevents shifts of terrain, tide or predators into the chamber.
	var dir := (p.fwd() * axes.y + p.fwd().cross(Vector3.UP) * axes.x).limit_length()
	var fast := sprint and not dir.is_zero_approx() and run.energy > 0.1 and not run.stamina.exhausted
	run.stamina.step(dt, fast)
	if run.stamina.exhausted: fast = false
	# Collision runs in tunnel coordinates. Convert once in each direction
	# so the colony, camera, odometer and surface all use the same metres.
	var metres := burrow.scale.x
	var delta := dir * _stride() * (1.93 if fast else 1.0) * dt / metres
	if run.caste == Run.mother(run.kind):
		# The reproductive stays with the eggs. Do not count a switch
		# or a push against the edge of the chamber as travel.
		delta *= 0.56
		delta.z = minf(delta.z, -(Burrow.BROOD - 0.18) - burrow.pos.z)
	var d := burrow.move(delta) * metres if dt > 0.0 else 0.0
	if fast: run.energy = maxf(0.0, run.energy - d * 0.023)
	travel += d
	run.advance("roam",d)
	if d > 0.0: _facing = lerp_angle(_facing, atan2(-dir.x,-dir.z), minf(1.0,dt*12.0))
	burrow.position = home + Vector3.DOWN * 0.25
	body.position = burrow.to_global(burrow.pos)
	body.basis = Basis(Vector3.UP,_facing)
	body.pose(run,dt,d/maxf(dt,0.001),0.0,false)
	burrow.tick(dt,_facing,run.carrying)
	burrow.view(p.aim(),_zoom)
	_ant_view(dt, d / maxf(dt, 0.001))
	run.stores = burrow.stores
	run.eggs = burrow.eggs
	var room := burrow.room()
	if _nest_room == room: return
	_nest_room = room
	if run.caste != "worker":
		if room == Burrow.Room.SHAFT: tell("Press E to call the guards.")
		return
	match room:
		Burrow.Room.SHAFT: tell("Press F to climb outside.")
		Burrow.Room.FOOD: tell("Food chamber. Press E to tend the stores.")
		Burrow.Room.NURSERY: tell("Nursery. Press E to feed the larvae.")

## Take control of another ant. Positions are local to this visit and
## switching does not count as moving, eating or rolling a new species.
func switch_ant() -> void:
	if not underground() or run.health <= 0.0 or not run.owns_nest(burrow.kind): return
	if run.carrying or burrow.ration:
		tell("Finish carrying the food before switching.")
		return
	var guard := Run.defender(run.kind)
	var next := run.next_caste()
	if run.caste == "worker": _worker_pos = burrow.pos
	elif run.caste == guard: _guard_pos = burrow.pos
	else: _mother_pos = burrow.pos
	run.caste = next
	burrow.set_caste(next)
	p.pitch = -0.08
	p.yaw = 0.0
	if next == "worker":
		burrow.pos = _worker_pos
		if burrow.room() == Burrow.Room.SHAFT: p.pitch = -0.27
		tell("Carry food to the store or feed the larvae.")
	elif next == guard:
		burrow.pos = _guard_pos
		p.yaw = PI
		p.pitch = 0.22
		tell("Call guards at the entrance or patrol outside.")
	else:
		burrow.pos = _mother_pos
		p.yaw = 1.3
		p.pitch = -0.17
		tell("Press E to lay eggs using stored food.")
	_facing = p.yaw
	_nest_room = burrow.room()
	run.pulse = 0.0
	_walk_nest(0.0, Vector2.ZERO, false)

func _tend_nest() -> void:
	if run.caste == Run.mother(run.kind):
		if burrow.room() != Burrow.Room.NURSERY: return
		if run.nest_wait > 0.0:
			tell("The next eggs are not ready yet.")
			return
		if burrow.stores < 1:
			tell("Have a worker bring food to the store.")
			return
		burrow.stores -= 1
		burrow.lay()
		run.nest_wait = 15.0
		run.energy = minf(1.0, run.energy + 0.08)
		run.pulse = 0.42
		run.stores = burrow.stores
		run.eggs = burrow.eggs
		tell("Eggs laid in the nursery.")
		return
	if run.caste == Run.defender(run.kind):
		if burrow.room() != Burrow.Room.SHAFT:
			tell("Walk toward the light to guard the entrance.")
			return
		if run.patrol > 0.0: return
		burrow.muster()
		run.patrol = 12.0
		run.pulse = 0.45
		tell("Guards at the entrance. Press F to patrol outside.")
		return
	match burrow.room():
		Burrow.Room.SHAFT:
			nest_action()
			return
		Burrow.Room.FOOD:
			if run.carrying:
				run.carrying = false
				burrow.stores += 1
				run.advance("deliver")
				tell("Food delivered to the colony.")
			elif burrow.ration:
				tell("Carry this portion deeper to the nursery.")
				return
			elif burrow.stores > 0:
				burrow.stores -= 1
				burrow.ration = true
				tell("Carry this portion deeper to the nursery.")
			else:
				tell("Gather fresh food outside first.")
				return
		Burrow.Room.NURSERY:
			if not burrow.ration:
				tell("Take a portion from the food chamber first.")
				return
			burrow.ration = false
			burrow.visits += 1
			var e := g.eco()
			e.pools.ants = minf(e.capacity.ants,e.pools.ants + 0.001)
			run.energy = minf(1.0,run.energy + 0.08)
			tell("The larvae have been fed.")
		_:
			tell("Carry this portion deeper to the nursery." if burrow.ration else "Follow the tunnel to the food chamber.")
			return
	run.pulse = 0.42
	run.wait = 0.8
