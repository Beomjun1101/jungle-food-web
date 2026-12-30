class_name Player
extends Node3D
## You, seen through the eyes of the animal you are. The body below you is the same body others
## see. What each animal can do stands in Roles; how it feels to move stands here.

signal said(text: String, seconds: float)
signal struck(what: String, n: Wildlife.Actor)      ## "miss", "hit" or "kill"; n is null for a miss
signal wounded
signal refused(what: int)           ## you asked for a strike or jump (1) or your skill (2) too soon, or without the strength

const FOREST_FAR := 420.0
const HUNGER := 0.8               ## part of a full stomach used in one day at rest; the ecosystem adds a little
const WIDE := 1.35                 ## how much more your attack catches than your body alone would touch
const FRONT := 1.15                ## how far from the middle of your view you can still strike, in radians
const TONGUE := [0.06, 0.13, 0.175, 0.28, 0.48]     ## seconds: mouth open, tongue at the insect, stuck, back in the mouth, swallowed
const PAWS := {"frog": 0.75, "tapeti": 0.35, "ocelot": 0.30, "caiman": 0.45, "jaguar": 0.30,
	"agouti": 0.32, "otter": 0.38, "puma": 0.30, "blackcaiman": 0.45,
	"rat": 0.36, "paca": 0.36, "armadillo": 0.42, "tegu": 0.45, "tayra": 0.36, "margay": 0.30}    ## how far, as part of the way from chest to eyes
const ROAR := 1.5                 ## seconds your mouth stays open for it
const BITE := 0.15                ## a crab or a few insects, as part of a day's food

var game: Game
var role := "ocelot"
var r: Dictionary = Roles.ALL.ocelot
var id := 0
var pos := Vector3.ZERO           ## your feet; for a fish, your eyes
var yaw := 0.0
var pitch := 0.0
var vel := Vector3.ZERO
var input: Dictionary = {}        ## forward, side, sprint, crouch, eat (held down)
var _from_water := false         ## the takeoff point, even if the jaws reach land
var air := 1.0                     ## reserve for swimmers that breathe at the surface
var _surfacing := false
var _hidden := 0.0
var _lash := 0.0
var scan := 0.0                   ## seconds of enhanced detection in the river
var sniff := 0.0                  ## seconds of fruit scent left
var slick := 0.0                  ## seconds that a frog's skin still pours out poison
var meal_part := 0.0              ## how much of the next bite from a body is done, 0..1
var stamina := Stamina.new()
var water := 1.0                  ## thirst; for a frog, how wet its skin is
var body_heat := 0.5              ## warmth relative to this animal's comfort, 0..1
var swimming := false
var cool := 0.0
var rest_special := 0.0           ## seconds until your skill is ready again
var rest_full := 1.0              ## and how long that was at first
var frenzy := 0.0
var frenzy_full := 7.5
var frozen := false
var bleeding := 0.0               ## health you will still lose from open wounds
var poison := 0.0                 ## and from poison in your body
var detected := {}                ## prey with stronger outlines, never a screen or map marker
var sensed: Array = []            ## what your special sense shows: {pos, power, kind}
var body: AnimalBody
var camera := Camera3D.new()
var crouched := 0.0
var _leap := -1.0                 ## seconds into a strike or jump, -1 when not
var _kind := ""                   ## which one: hit, jump, pounce or zigzag
var _go: Array = [1.0, 0.3, 0.1, 0.0]     ## and how it moves you: see Roles
var _leap_dir := Vector3.FORWARD
var _hit := false
var _want: Wildlife.Actor         ## the animal you leapt at
var tongue: Dictionary = {}       ## a frog's tongue while it is out: {t, bug, aim, tip, long, got, state}
var calm := false                 ## the player chose "Min" for camera shake
var toss := 0.0                   ## how far your head is thrown back for a bite, 0..1
var show_mouth := 0.0             ## for pictures: holds the mouth open
var gape := 0.0                   ## how wide your mouth is open, 0..1
var _lick: MeshInstance3D
var face: OwnFace
var _claws: Array = []
var _tasted := {}                 ## animals already in your field guide that you bit without killing
var _feed := 0.0
var _bob := 0.0
var _over := 0.0                  ## how far your eyes stand over your front paws
var _body_yaw := 0.0
var _sink := 0.0                  ## how fast your feet rise onto wood, or come down from it
var _y := 0.0
var _view_y := INF                ## the ground as your eyes follow it: hills yes, stones and small bumps hardly
var _view_rate := 0.0
var _new_here := 0                ## steps since you were put down somewhere: the first ones find the ground
var _up := Vector3.UP
var _hurt := 0.0
var _roll := 0.0
var _roar := 0.0
var _call := 0.0                  ## seconds left of your own roar
var _drifted := Vector3.ZERO       ## how far the river took you in this moment
var _snap := 0.0                  ## a quick bite at something already touching your jaws
var _held := 0.0                  ## the head stays back a moment after the jaws shut
var _sip := false                 ## the mouth is at the water, not at food
var _chewed := 0.0
var _meal_body := {}              ## which carcass this press of E started on
var _feed_at := Vector3.INF       ## the body you eat from
var _food := ""                   ## what you are eating: meat, grass, leaf or fruit
var _fed := 1.0                   ## how long this meal takes
var _feed_yaw := INF              ## where it lies
var _still := 0.0
var _look := 0.0
var _grown := -1.0
var _places: Array = []           ## where you searched for small food lately
var _clock := 0.0

func animal() -> Dictionary: return game.eco_of(id).animals.get(id, {"health": 0.0, "energy": 0.0, "quick": 1.0, "species": role, "size": 1.0})
func is_fish() -> bool: return r.moves == "fish"     ## fully aquatic movement, including the river dolphin
func takes_air() -> bool: return role in ["arapaima", "eel", "dolphin"]
func defensive() -> bool: return role in ["agouti", "rat", "paca", "armadillo"]

## A long tail behind the eyes adds neither jaw reach nor shoulder width.
func forebody() -> float:
	if role in ["boa", "anaconda"]: return body.length * 0.24
	if role == "eel": return body.length * 0.36
	if role in ["dolphin", "arapaima", "catfish", "tegu"]: return body.length * 0.6
	return body.length
func growth() -> float: return game.progress.growth
func power() -> float: return lerpf(0.55, 1.0, growth())
func fwd() -> Vector3: return Vector3(-sin(yaw), 0, -cos(yaw))
func aim() -> Vector3: return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))

## Where your eyes sit in your body.
func eye_in_body() -> Vector3:
	var h: Vector3 = body._rest[body._i.head] * body.size
	return Vector3(0, h.y * 0.955, h.z * 1.05)

## The least room your eyes keep above the ground or the water, however low you bend.
func room() -> float: return maxf(eye_in_body().y * 0.36, camera.near * 2.0)

## Bends and shakes may bring the eyes low, but never through what you stand on or swim in.
func _keep_clear(p: Vector3) -> Vector3:
	var h := game.world.ground(p)
	if is_fish(): p.y = clampf(p.y, h + 0.04, -0.03)
	else: p.y = maxf(p.y, maxf(h, 0.0) + room())
	return p

func dress(a: Dictionary) -> void:
	if body != null: body.queue_free()
	id = a.id
	role = a.species
	r = Roles.ALL[role]
	swimming = is_fish()         # not what your last life did
	body = AnimalBody.make(a.kind, a)
	add_child(body)
	body.wear()
	# A forward-facing swimmer cannot see its flank, gills or cut fin roots.
	# Leave the complete shadow in place, along with the separate biting rig.
	if is_fish(): body.mesh.visible = false
	_make_face()
	_make_claws()
	if camera.get_parent() == null:
		add_child(camera)
		camera.far = FOREST_FAR
		camera.current = true
	camera.fov = r.fov
	camera.near = clampf(eye_in_body().y * 0.12, 0.0025, 0.03)      # far trees need the rest of the depth, or they blink through each other
	if game.atmosphere != null: game.atmosphere.see_from(1.0 if is_fish() else eye_in_body().y)
	RenderingServer.global_shader_parameter_set("clear_near", clampf(eye_in_body().y * 0.4, 0.004, 0.14) if not is_fish() else 0.03)
	stamina = Stamina.new(game.web, a.kind)
	water = 0.9
	body_heat = 0.5
	_places = []
	_tasted = {}
	_want = null
	tongue = {}
	game.bugs.forget()
	game.shoals.forget()
	game.smalls.forget()
	sensed = []
	detected.clear()
	cool = 0.0
	rest_special = 0.0
	rest_full = 1.0
	air = 1.0
	_surfacing = false
	scan = 0.0
	_hidden = 0.0
	_lash = 0.0
	sniff = 0.0
	frenzy = 0.0
	slick = 0.0
	meal_part = 0.0
	_meal_body = {}
	bleeding = 0.0
	poison = 0.0
	crouched = 0.0
	vel = Vector3.ZERO
	_feed = 0.0
	_roll = 0.0
	_roar = 0.0
	_call = 0.0
	_snap = 0.0
	_held = 0.0
	_sip = false
	_hurt = 0.0
	_still = 0.0
	_leap = -1.0
	_kind = ""
	_from_water = false
	_grown = -1.0
	_grow(a)
	_y = pos.y
	_sink = 0.0
	_view_y = INF
	_body_yaw = yaw
	pitch = 0.0
	gape = 0.0
	toss = 0.0
	_food = ""
	_feed_yaw = INF
	_draw_body(0.0, 0.0)
	_draw_face(0.0)

func _grow(a: Dictionary) -> void:
	a.age = float(game.web.species[role].lifespan_days) * 0.15 * 0.5 * growth()   # half the adult weight when young
	if absf(growth() - _grown) < 0.004: return
	_grown = growth()
	body.grow(lerpf(0.62, 1.0, _grown))

# ------------------------------------------------------------------ skills

## The animal you would hit: in front of you, within reach, and with nothing solid between.
## The middle of your view counts for more than being near.
func target(reach: float, filter := Callable()) -> Wildlife.Actor:
	var eye := pos + Vector3(0, 0.0 if is_fish() else eye_in_body().y, 0)
	var look := aim() if is_fish() else fwd()
	var best: Wildlife.Actor = null
	var least := INF
	for n: Wildlife.Actor in game.wildlife.actors:
		var mid := n.pos + Vector3(0, n.body.length * 0.15, 0)
		var to := mid - eye
		var far := maxf(0.0, to.length() - n.body.length * 0.4)
		if far > reach: continue
		if not is_fish():
			if absf(to.y) > reach + n.body.length * 0.4: continue
			to.y = 0.0
		# a big animal fills more of your view
		var off := maxf(0.0, look.angle_to(to) - atan2(n.body.length * 0.4, maxf(to.length(), 0.05))) if to.length() > 0.01 else 0.0
		if off > FRONT or look.dot(to) <= 0.0: continue
		if filter.is_valid() and not filter.call(n): continue
		var cost := off * 2.0 + far / reach
		if cost < least and _open(eye, n):
			least = cost
			best = n
	return best

## Nothing solid between you and any part of it: over a root or a bank you still reach its back.
func _open(eye: Vector3, n: Wildlife.Actor) -> bool:
	if game.world.clear_way(eye, n.pos + Vector3(0, n.body.length * 0.15, 0)): return true
	return game.world.clear_way(eye, n.pos + Vector3(0, n.body._height * n.body.size * 0.85, 0))

## How far your attack reaches from where you stand.
func strike_reach() -> float:
	if r.click == "tongue": return reach()
	if r.click == "kick": return (body.length * 1.7 + 0.5) * WIDE
	return (r.hit[0] * lerpf(0.8, 1.0, growth()) * r.hit[1] + forebody()) * WIDE

## Would a click hit something now? The aiming cross shows it.
func in_reach() -> bool:
	if not game.alive: return false
	var far := strike_reach()
	if r.click == "tongue":
		return not _tongue_busy() and game.dangers.stun <= 0.0 and animal().energy <= 0.97 and not game.bugs.target(mouth_eye(), aim(), far).is_empty()
	if r.click == "kick": return game.wildlife.nearest(pos, far) != null
	var eye := pos + Vector3(0, 0.0 if is_fish() else eye_in_body().y, 0)
	if defensive(): return target(far, _hunter) != null
	if target(far, _can_eat) != null: return true
	return not game.smalls.within(eye, aim(), forebody() * WIDE + 0.08, 0.6).is_empty() or not game.web.link(role, "smallfish").is_empty() and not game.shoals.within(eye, aim(), far).is_empty()

func _tongue_busy() -> bool:
	return _leap >= 0.0 or not tongue.is_empty() or _feed > 0.0

## The mouse button: always your attack.
func attack() -> void:
	if game.dangers.stun > 0.0:            # your muscles do not obey
		refused.emit(1)
		return
	if r.click == "tongue":
		if _tongue_busy(): refused.emit(1)
		elif animal().energy > 0.97: said.emit("You are full. Hunger comes back as you move.", 2.0)
		else: _flick()
		return
	if _leap >= 0.0 and _kind == "jump" and _hit and not r.hit.is_empty():        # out of a jump, on to your prey
		if not stamina.spend(r.hit[2]):
			refused.emit(1)
			return
		_kind = "hit"
		_hit = false
		_want = target((_go[0] * _go[1] + forebody()) * WIDE)
		return
	if _leap >= 0.0 or cool > 0.0:
		refused.emit(1)
		return
	if r.click == "kick": _kick()
	else: _spring("hit", r.hit, 1)

## Space: always a jump. For a fish, a dart through the water.
func jump() -> void:
	if game.dangers.stun > 0.0:            # your muscles do not obey
		refused.emit(1)
		return
	if _leap >= 0.0 or cool > 0.0:
		refused.emit(1)
		return
	if swimming and r.moves == "walk":
		said.emit("You cannot jump while you swim.", 1.5)
		refused.emit(1)
		return
	_spring("jump", r.jump, 1)

## Begins a strike or jump. m: metres per second, seconds, strength, height.
func _spring(kind: String, m: Array, slot: int) -> bool:
	if not stamina.spend(m[2]):
		refused.emit(slot)
		said.emit("Too tired. Rest a moment.", 2.0)
		return false
	_let_go()
	_hidden = 0.0
	frozen = false
	_from_water = swimming
	_leap = 0.0
	_kind = kind
	_go = m
	_hit = kind in ["jump", "zigzag", "scurry", "splash"]     # these are for getting away, not for catching
	_feed = 0.0
	_leap_dir = aim() if is_fish() else fwd()
	_want = null
	if not _hit:
		if kind in ["rush", "gulp"]: return true   # hold the line through the shoal
		var filter := _hunter if defensive() else (_can_eat if kind in ["bound", "surge"] else Callable())
		_want = target((m[0] * m[1] + forebody()) * WIDE, filter)
		if _want != null:      # paws find what the eyes hold, but only a little
			var to := (_want.pos - pos) * (Vector3.ONE if is_fish() else Vector3(1, 0, 1))
			if to.length() > 0.05: _leap_dir = _leap_dir.slerp(to.normalized(), minf(1.0, 0.35 / maxf(_leap_dir.angle_to(to), 0.001))).normalized() if _leap_dir.angle_to(to) < 3.0 else _leap_dir
	return true

## A rabbit kicks backwards and sideways, hard enough to make a hunter think again.
func _kick() -> void:
	if not stamina.spend(0.12):
		refused.emit(1)
		said.emit("Too tired. Rest a moment.", 2.0)
		return
	cool = 0.7
	_leap = -1.0
	body.air = 0.6
	var n := game.wildlife.nearest(pos, strike_reach())
	if n == null:
		struck.emit("miss", null)
		return
	n.brain.alarm = 1.0
	n.vel = (n.pos - pos).normalized() * 2.0
	n.eco.hurt(n.id, 0.04 * power(), role)
	struck.emit("hit", n)
	if n.other is String and game.rng.randf() < lerpf(0.4, 0.8, growth()) / maxf(1.0, sqrt(n.kind.kg / 12.0)):
		_shake_off(n)
		said.emit("You kick the %s. It lets go." % n.kind.name.to_lower(), 2.5)

func _shake_off(n: Wildlife.Actor) -> void:
	n.brain.state = AnimalBrain.ALERT
	n.brain._timer = 4.0
	n.hunting = false
	n.other = null
	n.sig = 0.0
	n.think = 4.0

func _hide(seconds: float) -> void:
	_hidden = seconds
	for n: Wildlife.Actor in game.wildlife.actors:
		if n.hunting and n.other is String and n.pos.distance_to(pos) < 12.0:
			if n.pos.distance_to(pos) <= Wildlife.close_range(n.body.length): continue
			_shake_off(n)
			n.think = 0.25
			n.brain._timer = 0.25

## Digging samples the colony under this patch. Repeated digs deplete the same patch as E.
func _dig() -> void:
	if _waiting(): return
	if animal().energy > 0.97:
		said.emit("You are full. Hunger comes back as you move.", 2.0)
		return
	var here := game.world.global_xz(pos)
	_places = _places.filter(func(x: Array) -> bool: return _clock - x[1] < 420.0)
	if _places.any(func(x: Array) -> bool: return x[0].distance_to(here) < r.search):
		said.emit("You have searched here. Move on.", 2.5)
		return
	var e := game.eco_of(id)
	var nest := game.bugs.nearest_nest(pos, 0.65)
	if not nest.is_empty() and not game.world.clear_way(pos + Vector3.UP * 0.09, nest.p + Vector3.UP * 0.06): nest = {}
	var groups := ["termites", "ants"] if hash(here.floor()) % 2 == 0 else ["ants", "termites"]
	if not nest.is_empty(): groups = ["ants"]
	for group: String in groups:
		if e.biomass(group) < 0.05: continue
		if not _ready_for(r.cost, 4.0): return
		var had: float = animal().energy
		if not e.eat_pool(id, group, BITE * 1.6): break
		var kind: String = e._pick_kind(group) if nest.is_empty() else nest.kind
		if not nest.is_empty(): game.bugs.dig(nest)
		_places.append([here, _clock])
		_feed = 1.35
		_meal(group, kind, had, {"dug": true})
		said.emit("You eat: %s" % game.web.kinds[kind].name, 2.5)
		return
	said.emit("Nothing to eat here.", 2.5)

func _repel() -> void:
	var shock: bool = r.special == "shock"
	if not _ready_for(r.cost, 8.0 if shock else 5.0): return
	var radius := 3.0 if shock else 1.5
	var hits := 0
	if shock:
		game.made_sound.emit("zap")
		for fish: Dictionary in game.shoals.all:
			if pos.distance_to(fish.p) <= radius and game.world.clear_way(pos, fish.p):
				fish.stun = 3.0
				hits += 1
	else: _lash = 0.45
	for n: Wildlife.Actor in game.wildlife.actors:
		if not _hunter(n) or n.pos.distance_to(pos) > radius + n.body.length * 0.25: continue
		if shock and (game.world.ground(n.pos) >= 0.0 or n.pos.y > 0.1): continue
		if not _open(pos if shock else mouth_eye(), n): continue
		_shake_off(n)
		n.brain._start_flee(Vector2(pos.x - n.pos.x, pos.z - n.pos.z).normalized())
		n.vel = (n.pos - pos).normalized() * 2.0
		hits += 1
	struck.emit("hit" if hits else "miss", null)
	_sense()

## Q: the one skill of your animal.
func special() -> void:
	if game.dangers.stun > 0.0:            # your muscles do not obey
		refused.emit(2)
		return
	if r.special in ["scurry", "splash", "dig", "lash", "shock", "gulp", "coil"] and (_leap >= 0.0 or cool > 0.0 or _feed > 0.0):
		refused.emit(2)
		return
	if swimming and r.special in ["dig", "scurry"]:
		refused.emit(2)
		said.emit("Go ashore", 1.5)
		return
	match r.special:
		"scurry", "splash", "gulp":
			if _waiting(): return
			if r.special == "gulp" and animal().energy > 0.97:
				said.emit("You are full. Hunger comes back as you move.", 2.0)
				return
			if _spring(r.special, r.dash, 2):
				rest_full = {"scurry": 4.5, "splash": 5.0, "gulp": 6.0}[r.special]
				rest_special = rest_full
				if r.special == "scurry": _hide(1.8)
		"dig": _dig()
		"whiskers", "echo":
			if not _ready_for(r.cost, 11.0 if role == "catfish" else 9.0): return
			scan = 6.0 if role == "catfish" else 5.0
			_sense()
		"lash", "shock": _repel()
		"coil":
			if _waiting(): return
			var prey := target(forebody() * 1.25 + 0.45, _can_eat)
			if prey == null:
				said.emit("Nothing close enough to hold.", 2.0)
				refused.emit(2)
				return
			if not _spring("coil", [0.0, 1.0, r.cost, 0.0], 2): return
			_want = prey
			prey.pinned = 1.05
			prey.vel = Vector3.ZERO
			vel = Vector3.ZERO
			rest_full = 7.0
			rest_special = rest_full
		"sniff":
			if not _ready_for(0.06, 18.0): return
			sniff = 12.0
			if fruit_trail().is_empty(): said.emit("No fruit scent here. Keep moving.", 2.0)
		"rush", "bound", "surge":
			if _leap >= 0.0 or cool > 0.0:
				refused.emit(2)
				return
			var needs_water: bool = r.special in ["rush", "surge"]
			if swimming != needs_water:
				refused.emit(2)
				said.emit("Go ashore" if swimming else "Swim first", 1.5)
				return
			if not _waiting() and _spring(r.special, r.dash, 2):
				rest_special = {"rush": 5.0, "bound": 7.0, "surge": 8.0}[r.special]
				rest_full = rest_special
		"burst":
			if not _ready_for(0.12, 32.0): return
			slick = lerpf(5.0, 10.0, growth())
			water = maxf(0.0, water - 0.10)
			said.emit("Poison pours from your skin.", 2.0)
			for n: Wildlife.Actor in game.wildlife.actors:
				if n.pos.distance_to(pos) > 1.2 + n.body.length or (not n.other is String and game.web.link(n.a.species, role).is_empty()) or game.web.has_trait(n.a.species, "toxin_resistant"): continue
				n.eco.hurt(n.id, lerpf(0.08, 0.2, growth()), "poison")
				if n in game.wildlife.actors and n.eco.animals.has(n.id):
					_shake_off(n)
					n.brain._start_flee(Vector2(pos.x - n.pos.x, pos.z - n.pos.z).normalized())
		"zigzag":
			if _leap >= 0.0: return
			if swimming:
				said.emit("You cannot jump while you swim.", 1.5)
				return
			if _waiting() or not _spring("zigzag", r.dash, 2): return
			rest_full = 3.5
			rest_special = rest_full
			var side: float = input.get("side", 0.0)
			if side == 0.0: side = 1.0 if game.rng.randf() < 0.5 else -1.0
			_leap_dir = fwd().rotated(Vector3.UP, -signf(side) * 1.15)
			for n: Wildlife.Actor in game.wildlife.actors:
				if n.other is String and n.brain.state == AnimalBrain.CHARGE and n.pos.distance_to(pos) < 14.0 and game.rng.randf() < lerpf(0.35, 0.75, growth()): _shake_off(n)
		"pounce":
			if _leap >= 0.0: return
			if swimming:
				said.emit("You cannot jump while you swim.", 1.5)
				return
			if _waiting() or not _spring("pounce", r.dash, 2): return
			rest_full = 3.0
			rest_special = rest_full
		"roar":
			if not _ready_for(0.15, 25.0): return
			_roar = lerpf(4.0, 9.0, growth())
			_call = ROAR
			game.made_sound.emit("jaguar")
			for n: Wildlife.Actor in game.wildlife.actors:
				if n.pos.distance_to(pos) < lerpf(28.0, 50.0, growth()): _scare(n)
			_sense()
		"frenzy":
			var blood := not _blood(26.0).is_empty()
			if not blood:
				refused.emit(2)
				said.emit("There is no blood in the water.", 2.0)
				return
			if not _ready_for(0.1, 30.0): return
			frenzy = lerpf(5.0, 10.0, growth())
			frenzy_full = frenzy
			said.emit("Frenzy!", 1.5)
		"roll":
			var n := target(body.length * 1.05 * WIDE)
			if n == null:
				said.emit("Nothing close enough to hold.", 2.0)
				return
			if game.web.link(role, n.a.species).is_empty() or n.kind.relative > 3.0 * game.web.kinds[animal().kind].relative:
				said.emit(("You cannot hold an %s." if n.kind.name[0] in "AEIOU" else "You cannot hold a %s.") % n.kind.name.to_lower(), 2.5)
				n.brain.alarm = 1.0
				return
			if not _ready_for(0.3, 5.0): return
			_roll = 1.2
			n.eco.hurt(n.id, game.rng.randf_range(0.35, 0.6) * power(), role)
			n.brain.alarm = 1.0
			if not n.eco.animals.has(n.id): _took(n, false)
			elif n.a.health < 0.55 and game.eco_of(id).can_eat(id, n.id): _strike(n, true)
			else:
				struck.emit("hit", n)
				said.emit("The %s is still fighting." % n.kind.name.to_lower(), 2.0)

## An animal that hears you roar drops what it is doing and gets away from you.
func _scare(n: Wildlife.Actor) -> void:
	n.brain.alarm = 1.0
	n.feeding = 0.0
	if n.kind.relative > game.web.kinds[animal().kind].relative * 1.2: return       # nobody impresses a bigger hunter
	n.hunting = false
	n.brain.body.hunter = false
	n.other = "player"
	n.think = 1.2
	n.brain._start_flee(Vector2(pos.x - n.pos.x, pos.z - n.pos.z).normalized())

func _waiting() -> bool:
	if rest_special <= 0.0: return false
	refused.emit(2)
	said.emit("Not yet. %d seconds more." % ceili(rest_special), 1.5)
	return true

func _ready_for(cost: float, wait: float) -> bool:
	if _waiting(): return false
	if not stamina.spend(cost):
		refused.emit(2)
		said.emit("Too tired. Rest a moment.", 2.0)
		return false
	rest_special = wait
	rest_full = wait
	return true

func _hunter(n: Wildlife.Actor) -> bool:
	return n.other is String or not game.web.link(n.a.species, role).is_empty()

func _strike(n: Wildlife.Actor, held := false) -> void:
	if defensive():
		if not _hunter(n): return
		_shake_off(n)
		n.brain.alarm = 1.0
		n.vel = (n.pos - pos).normalized() * 1.6
		n.eco.hurt(n.id, clampf(n.a.health - 0.01, 0.0, 0.06 * power()), role)
		struck.emit("hit", n)
		return
	var e := game.eco_of(id)
	if e != n.eco and n.eco.animals.has(n.id):      # it stands across a region border
		n.eco.take_out(n.id)
		e.put_in(n.a)
		n.eco = e
	if not e.can_eat(id, n.id):
		if role == "piranha" and (n.life == Wildlife.Life.SWIM or n.kind.kg > e.mass(animal())): _nip(n)
		else:
			said.emit("%s is not your prey." % n.kind.name if game.web.link(role, n.a.species).is_empty() else "%s is too big or too strong for you." % n.kind.name, 3.0)
			n.brain.alarm = 1.0
		return
	var unseen := n.brain.state in [AnimalBrain.CALM, AnimalBrain.STALK] and n.brain.alarm < 0.35
	if game.rng.randf() < e.attack_risk(role, n.a.species):
		e.hurt(id, game.rng.randf_range(0.10, 0.28), n.a.species)
		hurt()
		game.dangers.warn(n.pos)
		if not e.animals.has(id): return
	var chance: float = (1.0 if _kind in ["pounce", "bound", "surge", "rush"] else float(r.grip)) * power() * animal().quick / n.a.quick + (0.25 if unseen else 0.0) + (0.2 if frenzy > 0.0 else 0.0)
	if role in ["caiman", "blackcaiman"] and not _from_water: chance *= 0.6
	if held or game.rng.randf() < clampf(chance, 0.15, 0.97):
		if e.kill(n.id, role): _took(n, unseen)
	else:
		n.brain.alarm = 1.0
		struck.emit("miss", n)
		n.vel = -fwd().rotated(Vector3.UP, game.rng.randf_range(-1, 1)) * n.fast * 0.7
		said.emit("It slipped away.", 2.0)

## It is dead, and its body lies there. Eating is another matter.
func _took(n: Wildlife.Actor, unseen: bool) -> void:
	game.wildlife.struck(n)
	game.wildlife.carcasses[-1]["own"] = true
	_killed(n, unseen)
	game.meet(n.a.kind)
	struck.emit("kill", n)
	said.emit("You caught: %s" % n.kind.name, 3.0)

## Piranhas really do live partly on fins, scales and small bites from fish much larger than they are.
func _nip(n: Wildlife.Actor) -> void:
	var a := animal()
	var had: float = a.energy
	var full: float = game.eco_of(id).daily_need(a) * float(game.web.species[role].reserve_days)
	var kg: float = minf(full * 0.022 * power() * (1.6 if frenzy > 0.0 else 1.0), full * (1.0 - a.energy))
	a.energy = minf(1.0, a.energy + kg / full)
	n.bleed = 10.0
	n.brain.alarm = 1.0
	n.eco.hurt(n.id, 0.05 * power(), role)
	_feed = 0.5
	var first := not _tasted.has(n.id)
	_tasted[n.id] = true
	_meal(n.a.species, n.a.kind, had, {"larger": n.kind.kg > game.web.kinds[a.kind].kg}, first)
	struck.emit("hit", n)
	said.emit("You bite a piece from: %s" % n.kind.name, 2.5)
	if not n.eco.animals.has(n.id): _took(n, false)

func _killed(n: Wildlife.Actor, unseen: bool) -> void:
	var wet := _water_near(n.pos, 3.0)
	var dark := game.cycle.darkness() > 0.4
	game.progress.note("kill", {"move": _kind if _leap >= 0.0 else "", "kind": n.a.kind, "group": n.a.species, "unseen": unseen, "place": (["dark"] if dark else []) + (["water"] if wet else ([] if dark else ["land"])),
		"shore": wet and game.web.species[n.a.species].group in ["mammal", "bird", "reptile"] and n.life != Wildlife.Life.SWIM})

## Tells your growth and quests what you just ate. had: how full you were before.
## first: this animal or plant is not in your records yet. More bites of it feed you, but it stays one.
func _meal(group: String, kind: String, had: float, more: Dictionary = {}, first := true) -> void:
	if animal().energy <= had: return          # nothing went down
	var l := game.web.link(role, group)
	_food = "meat" if game.web.species[group].group != "plant" else ("grass" if group in ["grass", "waterplants"] else ("fruit" if "fruit" in group else "leaf"))
	_fed = maxf(_feed, 0.3)
	var data := {"group": group, "kind": kind, "class": game.web.species[group].group, "pref": l.get("pref", 0.6),
		"share": maxf(0.0, animal().energy - had) * float(game.web.species[role].reserve_days), "frenzy": frenzy > 0.0}
	data.merge(more, true)
	if data.get("small", false):
		if scan > 0.0 and group in ["smallfish", "crabs", "prawns"]: data.scan = r.special
		if (group == "smallfish" and (role == "otter" or is_fish())) or role in ["tayra", "tegu"]:
			data.small = false     # staples count towards growth at the full rate
	if role == "otter" and group == "smallfish":
		data.rush = _kind == "rush" and _leap >= 0.0
	game.meet(kind, first)
	game.progress.ate(data)

# ------------------------------------------------------------------ eating and drinking

func _water_near(p: Vector3, d: float) -> bool:
	if game.world.ground(p) < 0.0: return true
	for k in 8: if game.world.ground(p + Vector3(cos(k * 0.785), 0, sin(k * 0.785)) * d) < 0.05: return true
	return false

## The nearest water you could step up to and drink from, or INF.
func shore() -> Vector3:
	if game.world.ground(pos) < -0.02: return pos
	var far := 1.6 + forebody()
	for part: float in [0.2, 0.4, 0.6, 0.8, 1.0]: for k in 12:
		var q := pos + Vector3(cos(yaw + k * TAU / 12.0), 0, sin(yaw + k * TAU / 12.0)) * far * part
		if game.world.ground(q) < 0.0: return Vector3(q.x, 0.0, q.z)
	return Vector3.INF

## Would E be a drink now?
func can_drink() -> bool:
	return r.moves == "walk" and water < 0.97 and _feed <= 0.0 and _leap < 0.0 and _roll <= 0.0 and tongue.is_empty() and shore() != Vector3.INF

## You step up to the water while you drink, so your tongue reaches it.
func _to_water(dt: float) -> void:
	if not _sip or _feed <= 0.0 or _feed_at == Vector3.INF or swimming: return
	var way := Vector3(_feed_at.x - pos.x, 0, _feed_at.z - pos.z)
	if way.length() < body.length * 0.5: return
	var to := pos + way.normalized() * minf(dt * 2.6, way.length() - body.length * 0.5)
	if game.world.push_out(to, body.length * 0.3).distance_to(to) < 0.01: pos = to

## E, pressed once: drink, or search the ground for small food. Held down over a body it eats: see _hold_meal.
func eat() -> void:
	if _feed > 0.0 or _leap >= 0.0 or not tongue.is_empty(): return
	if sniff > 0.0 and not swimming and animal().energy <= 0.97 and _eat_fruit(): return
	# at the water you drink, unless you stand over a body, hungrier than thirsty
	if can_drink() and (near_body().is_empty() or not can_eat_now() or water < animal().energy):
		var at := shore()
		water = minf(1.0, water + 0.4)
		_feed = 1.8 + Vector2(at.x - pos.x, at.z - pos.z).length() / 2.6
		_fed = _feed
		_food = ""
		_sip = true
		if at.distance_to(pos) > 0.05:
			_feed_at = at
			_feed_yaw = atan2(-(at.x - pos.x), -(at.z - pos.z))
		else: _feed_at = Vector3.INF         # not the place of an earlier meal
		said.emit("You drink.", 1.5)
		game.meet_in_water()
		return
	if swimming and r.moves in ["walk", "hop"]:
		if near_body().is_empty(): said.emit("You cannot eat while you swim.", 2.0)
		return
	if animal().energy > 0.97:
		said.emit("You are full. Hunger comes back as you move.", 2.0)
		return
	if role == "frog":
		_flick()
		return
	if near_body().is_empty(): _search()

## The dead body you stand over, if you would eat of it.
func near_body() -> Dictionary:
	var best := {}
	var least := INF
	for c: Dictionary in game.wildlife.carcasses:
		if not Wildlife.meat(c): continue
		var to: Vector3 = c.pos - pos
		if not is_fish() and absf(to.y) < 1.0 + forebody(): to.y = 0.0
		var d: float = to.length() - forebody() - c.body.length * 0.3
		if d >= 0.6 or not _likes_dead(c): continue
		if is_same(c, _meal_body): return c
		if d < least:
			least = d
			best = c
	return best

## Seconds of holding E for one meal: big mouths tear off big pieces, and that takes longer.
func meal_time() -> float: return 1.6 + 0.4 * [0, 1, 2, 3, 3, 4, 4][r.rank]

func can_eat_now() -> bool: return animal().energy <= 0.97 and _leap < 0.0 and _roll <= 0.0 and not _sip and tongue.is_empty()

func _hold_meal(dt: float, sprint: bool) -> void:
	var c := near_body() if input.get("eat", false) and not sprint and can_eat_now() else {}
	if c.is_empty() or not is_same(c, _meal_body):
		meal_part = 0.0
		_meal_body = c
	if c.is_empty(): return
	meal_part += dt / meal_time()
	_feed = maxf(_feed, 0.2)
	_fed = maxf(_feed, 0.3)
	_food = "meat"
	_feed_yaw = atan2(-(c.pos.x - pos.x), -(c.pos.z - pos.z)) if Vector2(c.pos.x - pos.x, c.pos.z - pos.z).length() > 0.1 else yaw
	_feed_at = c.pos
	var gap := Vector3(c.pos.x - pos.x, 0, c.pos.z - pos.z)
	var near: float = body.length * 0.6 + c.body.length * 0.12       # step up to it, so your mouth reaches it
	if is_fish():
		var to: Vector3 = c.pos - pos
		pos += to.normalized() * clampf(to.length() - near, 0.0, dt * 0.8)
	elif gap.length() > near:
		var step_ := pos + gap.normalized() * minf(dt * 1.2 * maxf(body.length, 0.1), gap.length() - near)
		if game.world.push_out(step_, body.length * 0.3).distance_to(step_) < 0.01: pos = step_
	if meal_part >= 1.0:
		meal_part = 0.0
		_eat_carcass(c)

## The same rule as in the ecosystem, also for an animal on the other side of a region border.
func _can_eat(n: Wildlife.Actor) -> bool:
	var l := game.web.link(role, n.a.species)
	return not l.is_empty() and game.web.takes(animal().kind, l) and n.kind.relative <= 3.0 * game.web.kinds[animal().kind].relative and (l.type != "wounded_only" or n.a.health < 0.5)

# ------------------------------------------------------------------ the frog's tongue

func mouth_eye() -> Vector3:
	if game.using_field_body: return camera.position
	return pos + Vector3(0, eye_in_body().y * lerpf(1.0, 0.66, crouched), 0)

## Where the tongue leaves your mouth: below your eyes and a little in front of them.
func mouth() -> Vector3:
	var e := eye_in_body()
	return mouth_eye() + Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Vector3(0, -e.y * 0.46, -body.length * 0.05)

## How far your tongue goes, from your eyes.
func reach() -> float: return body.length * 1.15 * WIDE

func _flick(diet := []) -> void:
	var bug := game.bugs.target(mouth_eye(), aim(), reach(), diet)
	var at: Vector3 = bug.p if not bug.is_empty() else _miss_tip()
	tongue = {"t": 0.0, "bug": bug, "aim": at, "tip": mouth(), "long": 0.0, "got": false, "state": "out"}
	# Insect models stand with their feet at y = 0. Catch the body and
	# keep that same point on the pad during the return.
	if not bug.is_empty():
		tongue.grip = Vector3.UP * (TinyShapes.size_of(bug.kind) * bug.big * 0.23)

## An empty strike aimed down stops at the soil under the cross. Lifting only
## the far end used to send the tongue beyond the point you were looking at.
func _miss_tip() -> Vector3:
	var eye := mouth_eye()
	var far := eye + aim() * reach() * 0.9
	if far.y >= game.world.ground(far) + 0.0008: return far
	for i in 7:
		var mid := eye.lerp(far, 0.5)
		if mid.y < game.world.ground(mid) + 0.0008: far = mid
		else: eye = mid
	return eye

## An insect that is not yet swallowed goes free again.
func _let_go() -> void:
	if tongue.is_empty(): return
	if tongue.state == "swallow": _swallowed()
	elif tongue.got:
		tongue.bug.state = ""
		tongue.bug.p.y = game.world.ground(tongue.bug.p)
	tongue = {}

func _lap(dt: float, swallow := Callable()) -> void:
	if tongue.is_empty(): return
	tongue.t += dt
	var t: float = tongue.t
	var bug: Dictionary = tongue.bug
	var from := mouth()
	if tongue.state == "out":
		if t >= TONGUE[0] and not tongue.has("launched"):
			tongue.launched = true
			game.made_sound.emit("tongue")
		if not bug.is_empty(): tongue.aim = bug.p + tongue.grip
		if t >= TONGUE[1]:             # the pad arrives
			tongue.state = "back"
			var near: bool = not bug.is_empty() and bug.state == "" and bug.p.distance_to(mouth_eye()) < reach() * 1.2 and game.world.clear_way(mouth_eye(), bug.p + Vector3(0, 0.004, 0))
			if near and game.rng.randf() >= Bugs.KINDS[bug.group].slip * lerpf(1.4, 0.7, growth()):
				tongue.got = true
				bug.state = "stuck"
				game.made_sound.emit("tongue_touch")
				struck.emit("hit", null)
			elif not bug.is_empty():
				said.emit("It got away.", 1.2)
				if bug.group == "flies": game.bugs.fly_off(bug)
				struck.emit("miss", null)
			else:
				var far := game.bugs.seen(mouth_eye(), aim(), 0.7)
				said.emit("Too far away. Get closer." if not far.is_empty() else "No small animal there.", 1.4)
				struck.emit("miss", null)
	if tongue.state == "back" and t >= TONGUE[3]:
		if not tongue.got:
			tongue = {}
			return
		# Hide it inside the mouth. Save it as gone only once it feeds you.
		bug.state = "mouth"
		tongue.state = "swallow"
	if tongue.state == "swallow" and t >= TONGUE[4]:
		if swallow.is_valid(): swallow.call(bug)
		else: _swallowed()
		tongue = {}
		return
	# Only a successful shot lingers on the insect. The rest of the forest
	# keeps moving, and the return and swallow deadlines stay the same.
	var release: float = TONGUE[2] if tongue.got else TONGUE[1]
	var part := smoothstep(TONGUE[0], TONGUE[1], t) if t < TONGUE[1] else 1.0 - smoothstep(release, TONGUE[3], t)
	tongue.tip = from.lerp(tongue.aim, part)
	tongue.long = from.distance_to(tongue.tip)
	if tongue.got and bug.state == "stuck": bug.p = tongue.tip - tongue.grip

## Only now have you eaten.
func _swallowed() -> void:
	var bug: Dictionary = tongue.bug
	var had: float = animal().energy
	if not game.eco_of(id).eat_pool(id, bug.group, Bugs.KINDS[bug.group].meal) or animal().energy <= had:
		bug.state = ""
		bug.p.y = game.world.ground(bug.p)
		said.emit("It got away.", 1.2)
		return
	game.bugs.take(bug)
	var tasted: Variant = game.bugs.tasted.get(bug.cell)
	if not tasted is Dictionary: tasted = {}
	var again: bool = tasted.has(bug.kind)
	tasted[bug.kind] = true
	game.bugs.tasted[bug.cell] = tasted
	_meal(bug.group, bug.kind, had, {"small": true, "same": again})
	game.made_sound.emit("gulp")
	said.emit("You eat: %s" % game.web.kinds[bug.kind].name, 1.6)

func _make_face() -> void:
	if face != null: face.queue_free()
	face = OwnFace.new()
	camera.add_child(face)
	face.setup(body, role)
	if _lick == null:
		_lick = MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 1.0; c.bottom_radius = 1.0; c.height = 1.0; c.radial_segments = 14; c.rings = 20
		var arr := c.get_mesh_arrays()
		var turn := Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, 0.5))
		arr[Mesh.ARRAY_VERTEX] = turn * (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		arr[Mesh.ARRAY_NORMAL] = Transform3D(turn.basis, Vector3.ZERO) * (arr[Mesh.ARRAY_NORMAL] as PackedVector3Array)
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		_lick.mesh = m
		var s := ShaderMaterial.new()
		s.shader = preload("res://actors/tongue.gdshader")
		_lick.material_override = s
		_lick.top_level = true
		_lick.extra_cull_margin = 1.0
		_lick.visible = false
		add_child(_lick)

## A cat keeps its claws hidden until it strikes. paw: [half a paw wide, how long the foot is]
const CLAWS := {"ocelot": [0.027, 0.045], "jaguar": [0.036, 0.050], "puma": [0.032, 0.048], "margay": [0.022, 0.039]}

func _make_claws() -> void:
	_claws = []
	if not CLAWS.has(role): return
	var paw: float = CLAWS[role][0]; var long: float = CLAWS[role][1]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var o := (i - 1.5) / 3.0
		OwnFace.cone(st, Vector3(o * paw * 1.7, -paw * 0.02, -long - paw * 0.50 + absf(o) * paw * 0.5), Vector3(o * paw * 0.3, -paw * 0.30, -paw * 0.95), paw * 0.15, 0.6)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.80, 0.74, 0.62)
	m.roughness = 0.25
	st.set_material(m)
	var mesh := st.commit()
	for n: String in ["fr4", "fl4"]:
		var at := BoneAttachment3D.new()
		at.bone_name = n
		body.skeleton.add_child(at)
		var x := MeshInstance3D.new()
		x.mesh = mesh
		x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		x.visible = false
		at.add_child(x)
		_claws.append(x)

## What your mouth should do now: x = how wide it is open, y = how far the head is thrown back.
func _mouth_wants(dt: float) -> Vector2:
	_call = maxf(0.0, _call - dt)
	_snap = maxf(0.0, _snap - dt)
	_held = maxf(0.0, _held - dt)
	if not tongue.is_empty(): return Vector2(smoothstep(0.0, TONGUE[0], tongue.t) * (1.0 - smoothstep(TONGUE[3], TONGUE[3] + 0.05, tongue.t)), 0.0)
	if _call > 0.0: return Vector2(smoothstep(0.0, 0.25, ROAR - _call) * smoothstep(0.0, 0.2, _call) * (0.62 + 0.07 * sin(_call * 34.0)), 1.55 * smoothstep(0.0, 0.3, _call))
	if _snap > 0.0:
		_held = 0.12
		return Vector2(1.0 if _snap > 0.07 else 0.0, 1.0)
	if _leap >= 0.0 and _kind in ["pounce", "hit", "rush", "bound", "surge", "gulp", "coil"]:
		if _kind == "coil" and _leap > 0.14: return Vector2(0.25, 0.65)
		if _hit or _leap >= _go[1]:
			_held = 0.16
			return Vector2(0.0, 1.0)
		return Vector2(smoothstep(0.0, 0.08, _leap), 1.0)
	if _held > 0.0: return Vector2(0.0, 1.0)
	if _roll > 0.0: return Vector2(0.12, 0.8)          # teeth locked in the prey
	if _feed > 0.0:
		_chewed += dt
		if _sip: return Vector2(0.35, 0.0)
		var gnaw := role in ["tapeti", "agouti", "rat", "paca"]
		var pace := 4.6 if gnaw else (3.2 if is_fish() else 2.1)
		var deep := 0.6 if gnaw else 0.5
		return Vector2(deep * pow(maxf(0.0, sin(_chewed * pace * TAU)), 0.7), 0.0 if gnaw else 0.85) * smoothstep(0.0, 0.25, _feed)
	_chewed = 0.0
	if r.moves == "walk" and stamina.value < 0.45 and vel.length() < r.walk * 1.2:       # out of breath
		return Vector2((0.45 - stamina.value) * (0.45 + 0.25 * sin(_clock * 13.0)), 0.0)
	return Vector2.ZERO

## Your muzzle, your jaw and your tongue, as your own eyes see them.
func _draw_face(dt: float) -> void:
	var want := _mouth_wants(dt)
	if show_mouth > 0.0: want = Vector2(show_mouth, 1.0)
	gape = move_toward(gape, want.x, dt * 22.0)
	toss = move_toward(toss, want.y, dt * (11.0 if want.y > toss else 5.0))
	face.pose(gape, toss, camera.fov)
	if _feed <= 0.0: _food = ""
	face.hold(_food, 1.0 - 0.9 * meal_part if meal_part > 0.0 else clampf(_feed / maxf(_fed, 0.01) * 1.15, 0.0, 1.0), gape)
	draw_tongue()
	_lap_water()

func draw_tongue() -> void:
	_lick.visible = not tongue.is_empty() and tongue.long > 0.0005
	if _lick.visible:
		# The camera eases over stones and small hops. Draw the root beneath
		# that moving eye, so its open end cannot appear in mid-air.
		var from := camera.transform * Vector3(0, -eye_in_body().y * 0.51, -camera.near * 0.6)
		var to: Vector3 = tongue.tip - from
		var up := Vector3.UP if absf(to.normalized().y) < 0.95 else fwd()
		_lick.transform = Transform3D(Basis.looking_at(to, up), from)
		var m: ShaderMaterial = _lick.material_override
		var t: float = tongue.t
		var back := smoothstep(TONGUE[1], TONGUE[2], t)
		var press := back * (1.0 - smoothstep(TONGUE[2], TONGUE[3], t)) if tongue.got else 0.0
		var pull := smoothstep(TONGUE[2] if tongue.got else TONGUE[1], TONGUE[3], t)
		m.set_shader_parameter("length_m", to.length())
		m.set_shader_parameter("wide", body.length * 0.032)
		# Keep the arch beneath the sticky tip even when aiming at full reach.
		var arch := minf(to.length() * 0.10, eye_in_body().y * 0.13)
		m.set_shader_parameter("bend", lerpf(arch, to.length() * (-0.025 if tongue.got else -0.065), back))
		m.set_shader_parameter("whip", sin(PI * pull) * (0.42 if tongue.got else 0.72))
		m.set_shader_parameter("press", press)

## A cat or a rabbit drinks with quick laps: the tongue goes down to the water, and draws some up.
func _lap_water() -> void:
	if not _sip or _feed <= 0.0 or r.moves != "walk" or not tongue.is_empty(): return
	var t := fposmod(_chewed * 3.2, 1.0)
	var out := sin(clampf(t / 0.62, 0.0, 1.0) * PI)
	if out < 0.05: return
	var place := camera.transform
	var L := body.length
	var n := face.nose()
	var from := place * (n + Vector3(0, -L * 0.012, L * 0.03))
	var to := place * (n + Vector3(0, -L * (0.012 + 0.012 * out), -L * 0.075 * out))
	_lick.visible = true
	_lick.transform = Transform3D(Basis.looking_at(to - from, camera.transform.basis.y), from)
	var m: ShaderMaterial = _lick.material_override
	m.set_shader_parameter("length_m", from.distance_to(to))
	m.set_shader_parameter("wide", L * 0.016)
	m.set_shader_parameter("bend", from.distance_to(to) * 0.3)
	m.set_shader_parameter("whip", 0.0)
	m.set_shader_parameter("press", 0.0)

func _likes_dead(c: Dictionary) -> bool:
	return not game.web.link(role, "carrion").is_empty() or not game.web.link(role, c.species).is_empty()

## Read the same four-metre cells as World._come_close. They hold real local plants,
## even where a chunk crosses the origin. Searching a patch empties it for seven minutes.
func plant_meals(edible: Dictionary, reach: float) -> Array:
	var found := []
	if edible.is_empty(): return found
	var w := game.world
	var here := w.global_xz(pos)
	var used := _places.filter(func(x: Array) -> bool: return _clock - x[1] < 420.0 and x[0].distance_to(here) < reach + r.search)
	for x in range(floori((here.x - reach) / World.CHUNK), floori((here.x + reach) / World.CHUNK) + 1): for z in range(floori((here.y - reach) / World.CHUNK), floori((here.y + reach) / World.CHUNK) + 1):
		var chunk: Variant = w._chunks.get(Vector2i(x, z))
		if chunk == null or not chunk.near: continue
		var base: Vector3 = chunk.node.position
		var q := pos - base
		for i in range(floori((q.x - reach) / 4.0), floori((q.x + reach) / 4.0) + 1): for j in range(floori((q.z - reach) / 4.0), floori((q.z + reach) / 4.0) + 1):
			for pair: Array in chunk.cells.get(Vector2i(i, j), []):
				var it: Dictionary = pair[0]
				if it.species == "" or not edible.has(game.web.kinds[it.species].group): continue
				var at: Vector3 = base + it.xf[pair[1]].origin
				if it.has("floats"): at.y = 0.0
				if at.distance_squared_to(pos) > reach * reach or at.y < -0.1: continue
				if not used.is_empty() and used.any(func(u: Array) -> bool: return u[0].distance_to(w.global_xz(at)) < r.search): continue
				found.append({"point": at, "kind": it.species})
	return found

func fruit_trail() -> Array:
	if r.special != "sniff" or sniff <= 0.0 or game.eco_of(id).biomass("fruit") < 0.05: return []
	var trail := plant_meals({"fruit": true}, 14.0)
	trail.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return pos.distance_squared_to(a.point) < pos.distance_squared_to(b.point))
	return trail

func _eat_fruit() -> bool:
	for fruit: Dictionary in fruit_trail():
		if pos.distance_to(fruit.point) > r.search: break
		if not game.world.clear_way(mouth_eye(), fruit.point + Vector3.UP * 0.06): continue
		var had: float = animal().energy
		if not game.eco_of(id).eat_pool(id, "fruit", BITE): return false
		_places = _places.filter(func(x: Array) -> bool: return _clock - x[1] < 420.0)
		_places.append([game.world.global_xz(fruit.point), _clock])
		_feed = 1.1
		_meal("fruit", fruit.kind, had, {"scented": true})
		said.emit("You eat: %s" % game.web.kinds[fruit.kind].name, 2.5)
		return true
	return false

## Every patch of ground holds its own small food, and it takes time to fill again.
func _search() -> void:
	# what lies before you comes first
	var near := game.smalls.within(pos + Vector3(0, body.length * 0.2, 0), fwd(), body.length * 0.9 + 0.35, 1.3)
	if not near.is_empty() and _swallow_small(near): return
	var here := game.world.global_xz(pos)
	_places = _places.filter(func(x: Array) -> bool: return _clock - x[1] < 420.0)
	for x: Array in _places:
		if x[0].distance_to(here) < r.search:
			said.emit("You have searched here. Move on.", 2.5)
			return
	var e := game.eco_of(id)
	var able := []
	var total := 0.0
	for l: Dictionary in game.web.eats(role):
		if not game.web.takes(animal().kind, l): continue
		if not e.pools.has(l.food) or l.food == "carrion" or e.biomass(l.food) < 0.05: continue
		var wet: bool = game.web.species[l.food].habitats == ["water"]
		if not is_fish() and wet and not _water_near(pos, 0.9 + body.length * 0.6): continue
		if not _really_there(l.food): continue
		var w: float = (0.15 + l.pref) * (0.3 + e.biomass(l.food))
		total += w
		able.append([w, l.food])
	if able.is_empty():
		said.emit("Nothing to eat here.", 2.5)
		return
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([floori(here.x / r.search / 1.5), floori(here.y / r.search / 1.5), int(_clock / 420.0), role])
	var pick := dice.randf() * total
	var food: String = able[-1][1]
	for o: Array in able:
		pick -= o[0]
		if pick <= 0.0:
			food = o[1]
			break
	var had: float = animal().energy
	var real := _one_of(food)
	if e.eat_pool(id, food, BITE):
		_places.append([here, _clock])
		_feed = 1.1 if r.rank < 3 else 2.5
		var k := e._pick_kind(food)
		if not real.is_empty():        # the very animal that was there
			k = real.school.kind if real.has("school") else real.kind
			if real.has("school"): game.shoals.take(real)
			else: game.smalls.take(real)
		_meal(food, k, had, {"small": true, "shocked": float(real.get("stun", 0.0)) > 0.0})
		said.emit("You eat: %s" % game.web.kinds[k].name, 2.5)

## A small fish from a school goes down whole.
func _snatch(f: Dictionary) -> void:
	var had: float = animal().energy
	var stunned := float(f.get("stun", 0.0)) > 0.0
	var missed: bool = not stunned and not (_kind in ["rush", "gulp"] and _leap >= 0.0) and game.rng.randf() > 0.55 + 0.35 * growth() * power()
	if missed or had > 0.97 or not game.eco_of(id).eat_pool(id, "smallfish", BITE * 0.6):
		said.emit("It got away.", 1.2)
		struck.emit("miss", null)
		f.school.scare = 1.6
		return
	struck.emit("hit", null)
	game.shoals.take(f)
	_feed = 0.5
	_meal("smallfish", f.school.kind, had, {"small": true, "shocked": stunned, "gulped": _leap >= 0.0 and _kind == "gulp"})
	said.emit("You eat: %s" % game.web.kinds[f.school.kind].name, 1.8)

## Small animals are eaten only where one really is. Plants and fruit stand everywhere.
func _really_there(food: String) -> bool:
	return not (food == "smallfish" or food in SmallAnimals.GROUPS) or not _one_of(food).is_empty()

func _one_of(food: String) -> Dictionary:
	var best := {}
	var least := maxf(r.search, 1.5)
	for b: Dictionary in (game.shoals.all if food == "smallfish" else game.smalls.all):
		if food != "smallfish" and b.group != food: continue
		var d := pos.distance_to(b.p)
		if d < least: least = d; best = b
	return best

func _swallow_small(b: Dictionary) -> bool:
	var had: float = animal().energy
	if had > 0.97 or not game.eco_of(id).eat_pool(id, b.group, BITE * 0.6): return false
	game.smalls.take(b)
	_feed = 0.7
	_meal(b.group, b.kind, had, {"small": true})
	said.emit("You eat: %s" % game.web.kinds[b.kind].name, 1.8)
	return true

func _eat_carcass(c: Dictionary) -> void:
	var a := animal()
	var had: float = a.energy
	var before: float = a.health
	var e := game.eco_of(id)
	var kg := e.eat_remains(id, minf(c.kg - c.full * 0.02, c.full * 0.5), c.species, 0.35, c.eco)      # never all of it: bones and skin are for the others
	if kg <= 0.0: return
	c.kg = maxf(0.0, c.kg - kg)
	_feed = 0.3
	_meal(c.species, c.kind, had, {"larger": game.web.kinds[c.kind].kg > game.web.kinds[a.kind].kg, "own": c.get("own", false) and c.age > 60.0}, not c.get("counted", false))
	game.made_sound.emit("gulp")
	if not c.get("counted", false): e.taste(id, c.kind)
	c["counted"] = true
	poison += float(a.get("dose", 0.0))
	a.erase("dose")
	if a.health < before - 0.05:
		hurt()
		said.emit("Poison! The %s carries toxins in its skin." % game.web.kinds[c.kind].name.to_lower(), 5.0)
	else: said.emit("You eat from the %s." % game.web.kinds[c.kind].name.to_lower(), 2.0)

func hurt() -> void:
	_hurt = 1.0
	wounded.emit()

# ------------------------------------------------------------------ living, moment by moment

func step(dt: float) -> void:
	_clock += dt
	cool = maxf(0.0, cool - dt)
	rest_special = maxf(0.0, rest_special - dt)
	scan = maxf(0.0, scan - dt)
	_hidden = maxf(0.0, _hidden - dt)
	_lash = maxf(0.0, _lash - dt)
	sniff = maxf(0.0, sniff - dt)
	frenzy = maxf(0.0, frenzy - dt)
	slick = maxf(0.0, slick - dt)
	_roar = maxf(0.0, _roar - dt)
	_roll = maxf(0.0, _roll - dt)
	_hurt = maxf(0.0, _hurt - dt * 1.3)
	_feed = maxf(0.0, _feed - dt)
	if _feed <= 0.0: _sip = false
	_to_water(dt)
	_hold_meal(dt, input.get("sprint", false) and input.get("forward", 0.0) > 0.1)
	var a := animal()
	_grow(a)
	var eye := eye_in_body()
	var h := game.world.ground(pos)
	swimming = is_fish() or (h < -eye.y * 0.76 and (_leap < 0.0 or _kind == "rush"))
	var f: float = input.get("forward", 0.0)
	var s: float = input.get("side", 0.0)
	var ahead := aim() if is_fish() else fwd()
	var wish := (ahead * f + Vector3(cos(yaw), 0, -sin(yaw)) * s).limit_length(1.0)
	var sprint: bool = input.get("sprint", false) and f > 0.1 and not stamina.exhausted and _leap < 0.0
	var crouch: bool = input.get("crouch", false) and not input.get("sprint", false) and not stamina.exhausted and _leap < 0.0
	if _leap < 0.0 and (cool <= 0.0 or sprint or crouch):
		stamina.step(dt, sprint and wish.length() > 0.1, crouch)
	if stamina.exhausted:
		sprint = false
		crouch = false
		input["crouch"] = false
	_needs(dt, a, sprint, wish.length() > 0.1)
	if not game.eco_of(id).animals.has(id): return
	crouched = move_toward(crouched, 1.0 if crouch else 0.0, dt * 4.0)
	_still = _still + dt if wish.is_zero_approx() and vel.length() < 0.05 and _leap < 0.0 else 0.0
	frozen = role == "tapeti" and crouch and crouched > 0.9 and _still > lerpf(2.5, 1.0, growth())
	# a hungry, thirsty or wounded animal is slower; a young one has shorter legs
	var fit := lerpf(0.72, 1.0, clampf(minf(minf(a.energy * 4.0, a.health * 1.6), water * 5.0), 0.0, 1.0)) * float(a.quick) * lerpf(0.8, 1.0, growth())
	var top: float = r.run if sprint else (r.stalk if crouch else r.walk)
	if swimming and not is_fish(): top = r.swim * (1.6 if sprint else (0.35 if crouch else 1.0))
	top *= fit * (1.0 - 0.45 * maxf(0.0, -f)) * (1.5 if frenzy > 0.0 else 1.0)
	if _feed > _fed - 0.8 and _feed > 0.0 and _feed_yaw != INF: yaw = lerp_angle(yaw, _feed_yaw, minf(1.0, dt * 6.0))
	if sprint: _feed = 0.0      # danger comes before dinner
	if _feed > 0.0 or _roll > 0.0 or game.dangers.stun > 0.0: top = 0.0
	if not tongue.is_empty():
		top *= 0.15       # you aim with your whole body
		if wish.is_zero_approx() and tongue.state == "out":
			# On releasing movement, brake the existing velocity as well as
			# the desired speed. A fast approach can still startle an insect.
			tongue.approach = float(tongue.get("approach", vel.length())) * maxf(0.0, 1.0 - 9.0 * dt)
			vel = vel.limit_length(top)
		else: tongue.erase("approach")
	if _leap >= 0.0: _in_leap(dt)
	else: vel = vel.lerp(wish * top, minf(1.0, dt * (5.0 if sprint else 9.0)))
	var arc := 0.0
	_drifted = Vector3.ZERO
	if swimming:            # a fish holds its place with little work; whoever paddles is carried along
		var with_it := _feed > 0.0 and _feed_at != Vector3.INF       # you hold on to what you eat, and drift with it
		var c := game.world.river.at(pos) * (0.35 if is_fish() and not with_it else 0.8) * minf(dt, 0.2)
		_drifted = Vector3(c.x, 0, c.y)
	if is_fish(): _swim(dt)
	else:
		var climb := maxf(eye.y * 0.8, 0.12)
		# up a steep root you climb: the next step waits until your feet are up
		var behind := clampf((game.world.ground(pos) - _y) / maxf(0.02, eye.y * 0.8), 0.0, 1.0) if _leap < 0.0 and not swimming else 0.0
		var next := game.world.walk(pos, pos + vel * minf(dt, 0.2) * lerpf(1.0, 0.1, behind) + _drifted, forebody() * 0.2, climb if _leap < 0.0 else maxf(climb, _go[3]))
		# and the side of a log is not walked into: you stay before it until your feet are nearly on top
		if (_leap < 0.0 or role in ["boa", "anaconda"]) and not swimming and game.world.ground(next) - _y > maxf(0.015, eye.y * 0.7):
			var slowly := pos.lerp(next, 0.1)
			next = Vector3(slowly.x, next.y, slowly.z)
		var way := Vector3(vel.x, 0, vel.z).normalized()
		var foot := game.world.tread(pos, _y, next, _sink, way, forebody() * 0.35 + Vector2(vel.x, vel.z).length() * 0.08, eye.y * 0.72, dt)
		if role in ["rat", "margay", "tayra", "tegu"] and not swimming:
			game.progress.note("moved", {"amount": Vector2(next.x - pos.x, next.z - pos.z).length()})
		if role == "otter" and swimming and not wish.is_zero_approx():
			# Count actual strokes, excluding the current and movement blocked by a bank.
			var travel := (next - pos - _drifted).dot(wish.normalized())
			if travel > 0.0: game.progress.note("swam", {"amount": travel})
		pos = next
		if _leap >= 0.0: arc = sin(clampf(_leap / _go[1], 0.0, 1.0) * PI) * _go[3]
		elif r.moves == "hop" and vel.length() > 0.04: arc = maxf(0.0, sin(body._phase * TAU)) * 0.02
		_y = foot[0]
		_sink = foot[1]
		pos.y = _y + arc
	_lap(dt)
	_draw_body(dt, arc)
	_draw_face(dt)
	_look -= dt
	if _look <= 0.0:
		_look = 0.25
		_sense()

## How much sun burns on you: none at night or in rain, little in the shade, much in a clearing at noon.
func exposure() -> float:
	var w: Dictionary = game.forest.weather
	var high := smoothstep(-0.05, 0.75, game.cycle.sun_elevation())
	return high * (0.5 + 0.9 * game.world.land.clearing(game.world.gx(pos.x), game.world.gz(pos.z))) * (1.0 - 0.65 * w.get("cloud", 0.3)) * (1.0 - 0.6 * w.rain)

func heat_state() -> String:
	if body_heat < 0.2: return "Cold"
	if body_heat > 0.8: return "Hot"
	return "Comfortable"

## The river buffers extremes. Mammals stay closer to their own temperature but warm up when running.
func _warm(dt: float, sun: float, rain: float) -> void:
	var warmth: float = game.forest.weather.warmth
	var around := lerpf(0.46, warmth, 0.38) if swimming else warmth + 0.16 * sun - 0.06 * rain
	var cold := game.web.has_trait(role, "cold")
	var target := around if cold else lerpf(0.5, around, 0.48)
	var effort := clampf(vel.length() / r.run, 0.0, 1.0)
	target = clampf(target + effort * (0.05 if cold else 0.18), 0.0, 1.0)
	body_heat = lerpf(body_heat, target, 1.0 - exp(-dt / (15.0 if cold else 32.0)))

func _needs(dt: float, a: Dictionary, sprint: bool, moving: bool) -> void:
	var day := dt / DayCycle.BODY_SECONDS
	var sun := exposure()
	var rain: float = game.forest.weather.rain
	_warm(dt, sun, rain)
	a.energy = maxf(0.0, a.energy - day * HUNGER * (4.0 if sprint else (1.3 if moving else 1.0)))
	match r.moves:
		"fish": water = 1.0
		"both": water = minf(1.0, water + dt * 0.1) if swimming else maxf(0.0, water - day * 1.5)
		"hop":
			# a frog drinks through its skin, and dries out in sun and wind
			if _water_near(pos, 0.12): water = minf(1.0, water + dt * 0.12)
			elif rain > 0.15: water = minf(1.0, water + dt * 0.03 * rain)
			else: water = clampf(water - day * (4.6 * sun - 0.8 * game.cycle.darkness()), 0.0, 1.0)
		_: water = maxf(0.0, water - day * (2.4 if sprint else 0.9) * lerpf(0.85, 1.5, minf(1.0, sun)))
	var e := game.eco_of(id)
	# wounds close, and poison is used up, but not at once
	if bleeding > 0.0:
		var x := minf(bleeding, dt * (0.010 if sprint else 0.006))
		bleeding = maxf(0.0, bleeding - x)
		e.hurt(id, x, "blood loss")
	if poison > 0.0 and e.animals.has(id):
		var x := minf(poison, dt * 0.012)
		poison = maxf(0.0, poison - x)
		e.hurt(id, x, "poison")
	# a fed animal heals, and faster while it rests: a deep wound takes some minutes
	if bleeding <= 0.0 and poison <= 0.0 and a.energy > 0.3 and water > 0.2:
		var stress := smoothstep(0.30, 0.50, absf(body_heat - 0.5))
		var recovery := 0.0022 if _still > 3.0 else 0.0011
		a.health = minf(1.0, a.health + dt * recovery * (1.0 - 0.1 * stress))
	if a.energy <= 0.0: e.hurt(id, day * 24.0 * 0.15, "hunger")
	if water <= 0.0: e.hurt(id, day * 24.0 * 0.4, "thirst")

func _in_leap(dt: float) -> void:
	_leap += dt
	var t: float = _leap / _go[1]
	vel = _leap_dir * _go[0] * lerpf(0.8, 1.0, growth()) * (1.0 if t < 1.0 else 0.0)
	if _kind == "coil" and not _hit:
		if t < 0.75: return
		_hit = true
		if _want in game.wildlife.actors and _want.eco.animals.has(_want.id) and _want.pos.distance_to(pos) < forebody() * 1.5 + 0.5 + _want.body.length * 0.5 and _open(mouth_eye(), _want):
			_strike(_want, true)
		else: struck.emit("miss", null)
	if not _hit:
		# Even if the prey is already touching your jaws, give the snap time to show.
		var first_touch := _leap < 0.07
		# paws reach down to the ground as well as up to the height of the leap
		var L := forebody()
		var front := pos + _leap_dir * L * 0.45
		var eye := pos + Vector3(0, 0.0 if is_fish() else eye_in_body().y, 0)
		var touch := func(n: Wildlife.Actor) -> bool:
			if (n.pos - pos).dot(_leap_dir) <= 0.0: return false
			if defensive() and not _hunter(n): return false
			if (_kind in ["bound", "surge", "coil"] or (is_fish() and role != "piranha")) and not _can_eat(n): return false
			return _open(eye, n)
		var held := func(n: Wildlife.Actor) -> bool: return n == _want and touch.call(n)
		var high := Vector3(front.x, (pos.y if is_fish() else _y) + L * 0.2, front.z)
		var low := front + Vector3(0, L * 0.2, 0)
		var n: Wildlife.Actor = null
		if _kind not in ["rush", "gulp"]:
			for tries: Array in [[high, held], [low, held], [high, touch], [low, touch]]:
				if n == null: n = game.wildlife.nearest(tries[0], L * 0.85 * WIDE + 0.03, tries[1])
		if n == null and _kind not in ["jump", "surge"] and not game.web.link(role, "smallfish").is_empty():
			var f := game.shoals.within(eye, _leap_dir, L * 0.75 * WIDE + (0.65 if _kind == "gulp" else 0.08))
			if not f.is_empty() and is_fish() and not game.world.clear_way(eye, f.p): f = {}
			if _kind == "rush" and f.is_empty():
				f = game.shoals.within(eye, Vector3(_leap_dir.x, -0.85, _leap_dir.z).normalized(), L * WIDE + 0.25)
				if not f.is_empty() and not game.world.clear_way(eye, f.p): f = {}
			if not f.is_empty():
				_hit = true
				_leap = maxf(_leap, _go[1] * 0.8)
				_snatch(f)
		if n == null and not _hit and _kind not in ["jump", "rush", "surge", "bound", "gulp", "coil"] and not defensive():
			var b := game.smalls.within(eye, _leap_dir, L * 0.75 * WIDE + 0.08)
			if not b.is_empty():
				_hit = true
				_leap = maxf(_leap, _go[1] * 0.8)
				struck.emit("hit", null)
				_swallow_small(b)
		if n != null:
			_hit = true
			_strike(n)
			_leap = maxf(_leap, _go[1] * 0.8)
		if first_touch and _hit: _snap = 0.15
	if t >= 1.0:
		if _kind == "splash" and not _from_water and game.world.ground(pos) < -eye_in_body().y * 0.76:
			_hide(2.0)
			game.progress.note("splashed", {})
		if not _hit:
			struck.emit("miss", null)
			said.emit("You missed.", 1.2)
		_leap = -1.0
		_want = null
		cool = 0.35 if is_fish() or _kind in ["jump", "zigzag"] else (0.9 if _kind in ["pounce", "bound"] else 0.55)

## A fish moves where it looks, and the river holds it on every side.
func _swim(dt: float) -> void:
	var w := game.world
	var next := pos + vel * minf(dt, 0.2) + _drifted
	if takes_air():
		if pos.y >= -0.26:
			air = minf(1.0, air + dt * 1.2)
			if air >= 0.95: _surfacing = false
		else:
			air = maxf(0.0, air - dt / (65.0 if role == "eel" else 90.0))
			if air <= 0.0: _surfacing = true
		if _surfacing: next.y = move_toward(pos.y, -0.09, 2.6 * dt)
	var here := w.ground(pos)
	_shallow(dt, here)
	if w.ground(next) > maxf(-0.3, here):
		var along_x := Vector3(next.x, next.y, pos.z)
		var along_z := Vector3(pos.x, next.y, next.z)
		if w.ground(along_x) <= maxf(-0.3, here): next = along_x
		elif w.ground(along_z) <= maxf(-0.3, here): next = along_z
		else: next = Vector3(pos.x, next.y, pos.z)
	next.y = maxf(clampf(next.y, w.ground(next) + 0.07, -0.07), w.ground(next) + 0.02)
	if role != "piranha" and not vel.is_zero_approx():
		# No credit for the current, going up for air or pushing against a bank.
		var stroke := next - pos - _drifted
		if _surfacing: stroke.y = 0.0
		var metres := clampf(stroke.dot(vel.normalized()), 0.0, vel.length() * minf(dt, 0.2))
		if metres > 0.0: game.progress.note("swam", {"amount": metres})
	pos = next
	_y = pos.y

## Creeks dry out in the dry season. A fish that stays too long lies in a puddle.
func _shallow(dt: float, bed: float) -> void:
	_dry_word = maxf(0.0, _dry_word - dt)
	if bed < -0.42: return
	if _dry_word <= 0.0 and game.forest.sky.tendency() < 0:
		_dry_word = 40.0
		game.dangers.warn(pos)
	if bed > -0.14: game.eco_of(id).hurt(id, dt * 0.012, "the dry season")
var _dry_word := 0.0

## Relative to eye height at the same gait. A longer body absorbs more of
## each footfall. Keep this independent of the species' absolute walking speed.
static func gait_motion(length_m: float) -> float:
	return 0.5 / (1.0 + 1.5 * sqrt(length_m))

## Your neck takes up what your feet feel. The eyes follow a slope without falling behind, but not every bump.
func _steady(dt: float) -> float:
	var room_ := eye_in_body().y * 0.45
	if _view_y == INF: _new_here = 3
	_new_here -= 1
	if _new_here >= 0 or absf(_view_y - _y) > body.length + 0.3 or swimming or dt <= 0.0:
		_view_y = _y; _view_rate = 0.0
		return _y
	var response := (2.5 if calm else 3.2) + 1.8 * gait_motion(body.length)
	# the lie of the land a little before and behind you: a bump is lost in it, a hill is not
	var lie := _y
	var quick := smoothstep(r.run * 0.35, r.run * 0.8, Vector2(vel.x, vel.z).length()) if _leap < 0.0 else 0.0
	var stride := Vector3(vel.x, 0, vel.z)
	if stride.length() > 0.05 and _leap < 0.0:
		var here := game.world.soil(pos)
		var top_ := _y
		for part: float in [-0.20, -0.10, 0.10, 0.20]:
			var there := _y + clampf(game.world.soil(pos + stride * part) - here, -room_ * 3.0, room_ * 3.0)
			lie += there
			top_ = maxf(top_, there)
		# whoever runs looks over the bumps, not into each hollow
		lie = lerpf(lie / 5.0, top_, 0.6 * quick)
	# never too far from where you stand: the further your eyes are from their place, the harder your neck pulls them
	# back. There is no fixed limit, because reaching one would be a jolt of its own. A runner may be further above
	# the ground than below.
	for i in ceili(dt / 0.02):
		var h := dt / ceili(dt / 0.02)
		var gap := _view_y - _y
		var far := absf(gap) / (room_ * (1.0 + 1.6 * quick) if gap > 0.0 else room_)
		var w := response * (1.0 + minf(far * far, 9.0) * 0.8)
		var off := lie - _view_y
		_view_rate += off * w * w * h / (1.0 + w * h)
		var advance := (_view_rate + off * 2.0 * w) * h / (1.0 + 2.0 * w * h)
		# Once the eyes catch up, residual motion must not swing the head
		# past its support and below the shoulders on the next frame.
		if stride.length_squared() < 0.0025 and _leap < 0.0 and off * (off - advance) <= 0.0:
			_view_y = lie
			_view_rate = 0.0
			break
		_view_y += advance
	return _view_y

func _draw_body(dt: float, arc: float) -> void:
	var v := vel.length() if is_fish() else Vector2(vel.x, vel.z).length()
	var face := yaw if v < 0.1 * body.length or input.get("forward", 0.0) <= 0.0 else atan2(-vel.x, -vel.z)
	_body_yaw = lerp_angle(_body_yaw, face, minf(1.0, dt * (3.0 if v < 0.1 else 10.0)))
	# The shoulders turn with a lowered head. Otherwise a fast sideways
	# glance can pull a whole foreleg across the centre of the picture.
	var splayed := body.shape in ["caiman", "tegu"]
	var swing := 0.25 if is_fish() else lerpf(0.70, 0.05 if splayed else 0.27, _over)
	_body_yaw = yaw - clampf(angle_difference(_body_yaw, yaw), -swing, swing)   # shoulders follow the eyes
	var high := clampf(arc / maxf(0.01, _go[3]) * 1.6, 0.0, 1.0) if _leap >= 0.0 else 0.0
	body.speed = v
	body.crouch = crouched
	body.afloat = move_toward(body.afloat, 1.0 if swimming else 0.0, dt * 2.0)
	body.air = high
	body.reach = high if _kind == "pounce" or role in ["puma", "jaguar"] else (0.6 if _leap >= 0.0 else 0.0)
	body.feed = move_toward(body.feed, 1.0 if _feed > 0.0 else 0.0, dt * 3.0)
	body.turn = clampf(angle_difference(_body_yaw, yaw), -1.0, 1.0)
	if _lash > 0.0: body.turn = sin(_lash * TAU / 0.45)
	# when you look down your head bends back over your paws; in a leap the paws go first
	var down := smoothstep(-0.2, -0.85, pitch) if not is_fish() else 0.0
	_over = lerpf(_over, down, minf(1.0, dt * 10.0) if dt > 0.0 else 1.0)
	# Lean back a little to see the front feet. Reaching for food brings
	# the head forward over the feet, even if the player is looking down.
	var peek := _over * (1.0 - body.feed) * (1.0 - (0.65 if splayed else 0.42) * crouched)
	# Mammals brace their feet below the chest. A wider field lets the
	# toes stay closer to the shoulders. Splayed limbs need the full reach.
	var braced := 0.83 if splayed or body.shape == "frog" else lerpf(0.735, 0.49, smoothstep(63.0, 88.0, r.fov))
	# The wide forelegs of a caiman brace a little further forward so
	# the toes stay below the snout when the head is lowered.
	if body.shape == "caiman": braced = 0.95
	body.peek = peek * braced
	if not is_fish() and not swimming and _leap < 0.0: body.feel(game.world, dt)
	else: body.forget_ground(dt)
	body.animate(dt)
	for x: MeshInstance3D in _claws:
		x.visible = body.reach > 0.15
		x.scale = Vector3(1.0, 1.0, maxf(0.05, smoothstep(0.1, 0.6, body.reach)))
	var eye := eye_in_body()
	var rest := float(PAWS.get(role, 0.0)) * absf(eye.z)
	var setback := eye.y * (0.36 if splayed or body.shape == "frog" else 0.16)
	var forth := maxf(maxf(0.0, rest - setback) * peek, body.reach * 0.75 * absf(eye.z))
	var ahead := Vector3(-sin(_body_yaw), 0, -cos(_body_yaw))
	var tall := eye.y / 0.42
	_bob += dt * v * 3.4 / maxf(0.2, tall)
	var motion := gait_motion(body.length)
	var pace := clampf(v / maxf(0.01, r.walk), 0.0, 1.45)
	var step := motion * pace if not calm else 0.0
	var shake := Vector3(sin(_hurt * 40.0), cos(_hurt * 33.0), 0) * _hurt * _hurt * (0.03 if not calm else 0.004) * minf(1.0, body.length)
	var spin := sin(_roll / 1.2 * PI) * (2.2 if not calm else 0.06)
	if is_fish():
		var tilt := Basis(Vector3.UP, _body_yaw) * Basis(Vector3.RIGHT, clampf(pitch, -0.9, 0.9))
		body.basis = tilt
		body.position = pos - tilt * Vector3(0, eye.y, eye.z)
		camera.position = _keep_clear(pos + shake)
		if _feed <= 0.0: _feed_at = Vector3.INF
		camera.rotation = Vector3(pitch, yaw, sin(_bob * 0.4) * 0.01 * step + _hurt * 0.06)
	else:
		_up = _up.lerp(Vector3.UP if swimming else game.world.slope(pos, clampf(body.length * 0.5, 0.03, 0.4)).lerp(Vector3.UP, 0.5), minf(1.0, dt * 12.0) if dt > 0.0 else 1.0).normalized()
		var up := _up
		var eased := _steady(dt) - _y - (arc * (1.0 - (0.0 if calm else 0.10 * motion)) if _leap < 0.0 else 0.0)      # small hops are felt in the legs, hardly in the eyes
		body.position = pos + ahead * (eye.z + forth) + Vector3(0, eased, 0)   # your chest sits just behind your eyes
		body.basis = Basis.looking_at((ahead - up * ahead.dot(up)).normalized(), up)
		var view := pos + Vector3(0, eye.y * lerpf(1.0, 0.66, crouched) - body.feed * eye.y * 0.45 + sin(_bob) * 0.0026 * tall * step + eased, 0) + shake
		# A snake's head is only centimetres off the ground. Let the neck absorb
		# the last drop off a root, including a slow frame or a glide into water.
		if role in ["boa", "anaconda"] and dt > 0.0:
			var travel := Vector2(view.x - camera.position.x, view.z - camera.position.z).length()
			if travel < body.length and absf(view.y - camera.position.y) < body.length:
				var lift := travel + maxf(eye.y * 7.5, 0.24) * minf(dt, 0.1)
				view.y = move_toward(camera.position.y, view.y, lift)
		camera.position = _keep_clear(view)
		# Bending to food must never turn the view past vertical into
		# one's own chest. The neck settles over the food, not behind it.
		var low := clampf(pitch - 0.5, -0.96, 0.0)
		if _feed_at != Vector3.INF:
			var to := _feed_at - camera.position
			low = clampf(atan2(to.y, maxf(0.01, Vector2(to.x, to.z).length())), -0.9, 0.0)
			if body.feed < 0.02 and meal_part <= 0.0 and _feed <= 0.0: _feed_at = Vector3.INF
		camera.rotation = Vector3(lerpf(pitch, low, clampf(body.feed, 0.0, 1.0)), yaw, sin(_bob * 0.5) * 0.0010 * step + _hurt * 0.06 + spin)
	_hang_arms()
	var fast: bool = v > maxf(r.walk * 1.10, r.run * 0.55)
	camera.fov = lerpf(camera.fov, r.fov + (9.0 if (fast or frenzy > 0.0) and not calm else 0.0), minf(1.0, dt * 5.0))

## Your arms come from below and behind your eyes, wherever you look.
func _hang_arms() -> void:
	var high := camera.position.y - (game.world.ground(camera.position) if not is_fish() else camera.position.y - 0.03)
	RenderingServer.global_shader_parameter_set("own_eye", Vector4(camera.position.x, camera.position.y, camera.position.z, clampf(high, 0.004, 1.0)))
	if not body._i.has("fr1"): return
	var sk := body.skeleton
	var place := sk.transform
	var n := sk.get_parent()
	while n != self:
		place = (n as Node3D).transform * place
		n = n.get_parent()
	var here := place.affine_inverse() * camera.transform
	var s := body.size
	var wide: float = maxf(absf(body._rest[body._i.fr1].x), eye_in_body().y / s * 0.22)
	var low := body._height * 0.75
	var side := 1.0 if body._rest[body._i.fr1].x > 0.0 else -1.0
	body.hang(here * (Vector3(wide * side, -low, low * 0.25) * s), here * (Vector3(-wide * side, -low, low * 0.25) * s))

func cover() -> float:
	if _hidden > 0.0: return 0.96
	if frozen: return lerpf(0.92, 0.99, growth())
	if is_fish(): return 0.3 + crouched * 0.3
	if role in ["caiman", "blackcaiman", "anaconda"] and swimming: return clampf(0.9 - vel.length() * 0.25, 0.1, 0.9)   # only your eyes are above water
	var closed := 0.24 if game.world.land.clearing(game.world.gx(pos.x), game.world.gz(pos.z)) < 0.2 else 0.0
	var low := lerpf(0.14, 0.48, clampf(_still * 2.0, 0.0, 1.0))
	return minf(0.9, crouched * low + closed + (0.18 if role == "frog" else 0.0))

## How much of your sound others hear.
func loudness() -> float:
	if role in ["ocelot", "puma", "margay"] and crouched > 0.5: return lerpf(0.25, 0.05, growth())
	return 0.35 if crouched > 0.5 or is_fish() else 1.0

# ------------------------------------------------------------------ special senses

func _blood(reach: float) -> Array:
	var out := []
	for c: Dictionary in game.wildlife.carcasses:
		if c.pos.distance_to(pos) < reach and game.world.ground(c.pos) < 0.0: out.append(c.pos)
	for n: Wildlife.Actor in game.wildlife.actors:
		if n.pos.distance_to(pos) < reach and (n.a.health < 0.85 or n.bleed > 0.0) and game.world.ground(n.pos) < 0.0: out.append(n.pos)
	return out

func _sense() -> void:
	sensed = []
	detected.clear()
	var reach: float = {"frog": 6.0, "piranha": 45.0, "tapeti": 36.0, "ocelot": 0.0, "caiman": 30.0, "jaguar": 48.0,
		"agouti": 24.0, "otter": 22.0, "puma": 38.0, "blackcaiman": 36.0,
		"rat": 22.0, "paca": 26.0, "armadillo": 19.0, "tegu": 17.0, "margay": 0.0, "tayra": 33.0,
		"catfish": 13.0, "eel": 15.0, "arapaima": 20.0, "dolphin": 21.0, "boa": 18.0, "anaconda": 26.0}[role] * lerpf(0.6, 1.0, growth())
	var wind: Vector2 = game.forest.weather.wind
	for n: Wildlife.Actor in game.wildlife.actors:
		var d := n.pos.distance_to(pos)
		if role == "dolphin" and scan > 0.0 and d < 28.0 and n.life == Wildlife.Life.SWIM and _can_eat(n):
			detected[n.id] = true
			continue
		if _roar > 0.0 and d < 50.0:
			if _can_eat(n): detected[n.id] = true
			else: sensed.append({"pos": n.pos, "power": 1.0, "kind": "fear"})
			continue
		if reach <= 0.0 or d > reach: continue
		var v := n.vel.length()
		var near := 1.0 - d / reach
		var previous := sensed.size()
		match role:
			"piranha":
				if (n.a.health < 0.85 or n.bleed > 0.0) and game.world.ground(n.pos) < 0.0 and _can_eat(n): detected[n.id] = true
			"frog": if v > 0.05: sensed.append({"pos": n.pos, "power": near, "kind": "move"})
			"tapeti", "agouti", "armadillo", "rat", "paca": if v > 0.15 or n.body.feed > 0.5: sensed.append({"pos": n.pos, "power": near, "kind": "sound"})
			"caiman", "blackcaiman", "otter", "anaconda", "catfish", "eel", "arapaima", "dolphin": if v > 0.05 and _water_near(n.pos, 1.0): sensed.append({"pos": n.pos, "power": near, "kind": "ripple"})
			"tegu", "boa": if v > 0.12 and n.life == Wildlife.Life.GROUND: sensed.append({"pos": n.pos, "power": near, "kind": "move"})
			"jaguar", "puma", "tayra":
				var blow := wind.normalized().dot(Vector2(pos.x - n.pos.x, pos.z - n.pos.z).normalized())
				if blow > 0.2: sensed.append({"pos": n.pos, "power": near * blow, "kind": "scent"})
		if sensed.size() > previous and _can_eat(n):
			sensed.pop_back()
			detected[n.id] = true
