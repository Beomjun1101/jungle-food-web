class_name Wildlife
extends Node3D
## Shows the animals of the ecosystem that are near the player. Every body here is a real
## individual from the simulation: if it eats, is eaten or starves here, the forest knows.

signal happened(what: String, data: Dictionary)

const BirdForaging := preload("res://actors/bird_foraging.gd")
const BirdNests := preload("res://world/bird_nests.gd")
const LEAVE := 78.0
enum Life { GROUND, PERCH, SOAR, SWIM }

class Actor extends RefCounted:
	var id := 0
	var eco: Ecosystem
	var a: Dictionary
	var s: Dictionary
	var kind: Dictionary
	var body: AnimalBody
	var brain: AnimalBrain
	var life := Life.GROUND
	var pos := Vector3.ZERO
	var yaw := 0.0
	var vel := Vector3.ZERO
	var goal := Vector3.INF         ## perch it is flying or leaping to
	var from := Vector3.ZERO
	var trip := 0.0
	var nest: BirdNests.Site
	var crop := ""            ## the food it is flying toward
	var blocked := 0.0        ## walking without advancing
	var detour := 0.0         ## keep a turn long enough to get around the obstacle
	var pinned := 0.0        ## held by a constrictor
	var think := 0.0
	var rest := 0.0
	var feeding := 0.0
	var cool := 0.0
	var other: Variant = null       ## who it is paying attention to: an Actor or "player"
	var sig := 0.0
	var hunting := false
	var fast := 5.0
	var slow := 0.6
	var up := Vector3.UP
	var path: Array = []            ## the way it climbs: points along branches and trunk
	var level := INF                ## height of its feet, without the hop
	var rate := 0.0                 ## how fast it rises onto wood, or comes down from it
	var tick := 0
	var flow := Vector2.ZERO        ## the current where it swims
	var bleed := 0.0
	var lead: Actor = null          ## the one its herd keeps close to
	var deed := ""                  ## what it is going for: drink or fruit
	var spot := Vector3.INF         ## and where that is
	var remains := {}               ## the dead body it goes to or eats from
	var asleep := false              ## resting in its quiet hours: it moves little and notices less
	var noted := false         ## you have looked at this one closely
	var nap := 0.0                  ## seconds until it thinks about resting again
	var idle := 0.0                 ## seconds until it thinks of something to do

var world: World
var forest: Forest
var web: FoodWeb
var actors: Array = []
var carcasses: Array = []          ## {pos, species, kind, kg, full, body, age, by, bones, decay}: see _rot
var limit := 30
var appear := Vector2(20.0, 58.0)  ## how far away animals come into the picture
var invite: Array = []             ## groups that matter to you: your hunters and your prey
var hunters: Array = []            ## and of these the ones that eat you
var light := 1.0                   ## 0 deep night, 1 day
var hour := 12.0
# the player, as the animals sense them
var player := {"on": false, "id": 0, "species": "ocelot", "pos": Vector3.ZERO, "speed": 0.0, "crouch": 0.0, "cover": 0.0, "length": 1.0, "mass": 1.0, "loud": 1.0}
var player_eco: Ecosystem
var _rng := RandomNumberGenerator.new()
var _wait := 0.0
var _frame := 0
var _followers: Array = []        ## one new body per visit, even when a herd arrives
var _replace_after := 0.0

## Animals that live together, and how many you may meet at once.
const HERD := {"peccary": 7, "capybara": 5, "coati": 6, "squirrelmonkey": 6, "capuchin": 5, "howler": 4, "smallfish": 9, "piranha": 5, "tambaqui": 3, "otter": 4,
	"macaw": 3, "hoatzin": 4, "toucan": 2, "bat": 4, "vulture": 3, "deer": 2, "curassow": 2, "dolphin": 2}

const FLYERS := ["macaw", "toucan", "hoatzin", "kingfisher", "owl", "antbird", "hummingbird", "bat", "vampire", "curassow", "harpy"]     # a harpy hunts from a branch, not from the sky
const SOARERS := ["vulture"]
## They never leap. They climb along branch and trunk, this many metres in a second.
const CLIMBERS := {"sloth": 0.12, "boa": 0.10, "viper": 0.08, "anteater": 0.25, "iguana": 0.30, "opossum": 0.40}
const TREE := ["sloth", "squirrelmonkey", "capuchin", "howler", "treefrog", "iguana"]
const WATER := ["smallfish", "piranha", "tambaqui", "catfish", "arapaima", "eel", "stingray", "dolphin", "manatee"]
const BANK := ["caiman", "blackcaiman", "turtle", "otter", "anaconda", "capybara"]

func setup(w: World, f: Forest, r_seed: int) -> void:
	world = w
	forest = f
	web = f.web
	_rng.seed = r_seed

## land: only what stands, lies or sits on land moves; fish and floating bodies stay with the water.
func shift(move: Vector3, land := false) -> void:
	for n: Actor in actors:
		if land and n.life == Life.SWIM: continue
		n.pos += move
		n.from += move
		if n.goal != Vector3.INF: n.goal += move
		for i in n.path.size(): n.path[i] += move
		if n.spot != Vector3.INF: n.spot += move
		n.body.position += move
	for c: Dictionary in carcasses:
		if land and world.ground(c.pos) < -0.3 and c.pos.y > world.ground(c.pos) - move.y + 0.10: continue
		c.pos += move
		c.body.position += move
		if c.decay != null: c.decay.position += move

func step(dt: float, eye: Vector3, facing: Vector3) -> void:
	_frame += 1
	_replace_after -= dt
	_wait -= dt
	if _wait <= 0.0:
		_wait = 0.12
		_arrange(eye, facing)
	for n: Actor in actors.duplicate():
		if not n.eco.animals.has(n.id):   # died of hunger, age or an accident
			_fall(n)
			continue
		_live(n, dt)
		if n not in actors: continue
		var d := n.pos.distance_to(eye)
		n.tick += 1
		var every := 1 if d < 24.0 else (2 if d < 42.0 else 4)
		if n.tick % every == 0:
			if d < 24.0 and n.life == Life.GROUND: n.body.feel(world, dt * every)
			n.body.animate(dt * every)
			n.body.set_detail(d)
	for c: Dictionary in carcasses.duplicate():
		_rot(c, dt)

# ------------------------------------------------------------------ who is here

func _arrange(eye: Vector3, facing: Vector3) -> void:
	var close := 0
	var farthest: Actor
	var far := 37.0
	for n: Actor in actors.duplicate():
		var d := n.pos.distance_to(eye)
		if d > LEAVE * (2.0 if n.life == Life.SOAR else 1.0): _leave(n); continue
		if d < 24.0 and not n.asleep: close += 1
		if d > far and not n.hunting and n.pinned <= 0.0 and n.feeding <= 0.0 and not facing_sees(n.pos, eye, facing):
			farthest = n
			far = d
		# who sleeps through these hours lies hidden; its place goes to one that is up and about
		if n.asleep and d > 24.0 and _rng.randf() < 0.02 and n.eco.liveliness(n.a, hour) < 0.25 and not facing_sees(n.pos, eye, facing): _leave(n)
	if limit <= 0: return
	# A distant troop can otherwise fill every slot and leave the ground empty indefinitely.
	var sparse := close < clampi(limit / 5, 3, 7)
	if actors.size() >= limit:
		if not sparse or _replace_after > 0.0 or farthest == null or farthest not in actors: return
		_leave(farthest)
		_replace_after = 2.0
	_eye = eye
	_facing = facing.normalized()
	if not _followers.is_empty():
		var next: Array = _followers.pop_front()
		var lead: Actor = next[0]
		if lead in actors and lead.eco.animals.has(next[1]):
			_join(lead, lead.eco.animals[next[1]])
		return
	var a := _rng.randf() * TAU
	var r := _rng.randf_range(appear.x, appear.y)
	var local := sparse and _rng.randf() < 0.8
	if local: r = _rng.randf_range(minf(appear.x, 12.0), 21.0)
	var p := eye + Vector3(cos(a), 0, sin(a)) * r
	# never appear in plain view close by
	if r < 40.0 and Vector2(facing.x, facing.z).normalized().dot(Vector2(cos(a), sin(a))) > 0.45: return
	var eco := forest.region_at(world.global_xz(p))
	var ids := eco.animals.keys()
	if ids.is_empty(): return
	# A random resident fills most places. Reserve some for edible species
	# and a few for hunters, without taking the rarest of every three draws.
	var best := {}
	for i in 3:
		var c: Dictionary = eco.animals[ids[_rng.randi() % ids.size()]]
		if not c.held and not c.player:
			best = c
			break
	var threats := 0
	for n: Actor in actors:
		if n.a.species in hunters: threats += 1
	var draw := _rng.randf()
	var threat := not local and not hunters.is_empty() and threats < maxi(1, limit / 7) and draw < 0.16
	if threat or (not invite.is_empty() and draw < (0.58 if local else 0.48)):
		var from := hunters if threat else invite
		for attempt in 4:
			var sp: String = from[_rng.randi() % from.size()]
			if not threat and sp in hunters: continue
			var near: Array = eco._by_species.get(sp, [])
			if near.is_empty(): continue
			var c: Dictionary = eco.animals[near[_rng.randi() % near.size()]]
			if c.held or c.player: continue
			best = c
			break
	if best.is_empty(): return
	if local and best.species in hunters and r < appear.x: return
	if _rng.randf() > maxf(0.06, eco.liveliness(best, hour)): return
	bring(eco, best, p, true)

static func facing_sees(p: Vector3, eye: Vector3, facing: Vector3) -> bool: return (p - eye).normalized().dot(facing.normalized()) > 0.3

var _eye := Vector3.INF
var _facing := Vector3.FORWARD
## Would you see an animal of this size at p come out of nothing?
func _in_view(p: Vector3, long: float) -> bool:
	if _eye == Vector3.INF: return false
	var to := p - _eye
	if to.length() > 8.0 + long * 30.0 or to.normalized().dot(_facing) < 0.35: return false
	return world.clear_view(_eye, p + Vector3(0, long * 0.2, 0)) or world.clear_view(_eye, p + Vector3(0, long * 0.6, 0))

## Brings an animal near you, with the others of its herd that really live here.
func bring(eco: Ecosystem, a: Dictionary, p: Vector3, gradual := false) -> Actor:
	var first := add(eco, a, p, true)
	if first == null or not HERD.has(a.species): return first
	var want: int = _rng.randi_range(maxi(1, HERD[a.species] / 2), HERD[a.species]) - 1
	var all: Array = eco._by_species.get(a.species, []).duplicate()
	for i in mini(all.size(), 40):
		if want <= 0: break
		var c: Dictionary = eco.animals[all[_rng.randi() % all.size()]]
		if c.held or c.player: continue
		if gradual:
			if actors.size() + _followers.size() >= limit: break
			if _followers.any(func(x: Array) -> bool: return x[1] == c.id): continue
			_followers.append([first, c.id])
		elif not _join(first, c): continue
		want -= 1
	return first

func _join(first: Actor, c: Dictionary) -> bool:
	if c.held or c.player: return false
	var wide := maxf(1.5, first.body.length * 3.0)
	var n := add(first.eco, c, first.pos + Vector3(_rng.randf_range(-wide, wide), 0, _rng.randf_range(-wide, wide)), true)
	if n == null: return false
	n.lead = first
	n.yaw = first.yaw
	return true

func _life_of(sp: String) -> Life:
	if sp in WATER: return Life.SWIM
	if sp in SOARERS: return Life.SOAR
	if sp in FLYERS or sp in TREE: return Life.PERCH
	return Life.GROUND

## Puts one real animal into the world near p, if there is a fitting place.
func add(eco: Ecosystem, a: Dictionary, p: Vector3, unseen := false) -> Actor:
	var life := _life_of(a.species)
	var kind := eco.kind_of(a)
	if kind.get("in", "") == "canopy" and life == Life.GROUND and web.species[a.species].group in ["mammal", "reptile"]: life = Life.PERCH
	var h := world.ground(p)
	match life:
		Life.SWIM:
			var deep := maxf(0.55, 0.36 * _long(kind.kg))        # large bodies keep to the river
			for i in 14:
				if h < -deep: break
				p += Vector3(_rng.randf_range(-9, 9), 0, _rng.randf_range(-9, 9))
				h = world.ground(p)
			if h > 0.05 - deep: return null
			p.y = lerpf(h + 0.15, -0.12, _rng.randf())
		Life.PERCH:
			var q := _perch(p, 16.0, a.species)
			if q == Vector3.INF: return null
			p = q
		Life.SOAR: p.y = maxf(h, 0.0) + _rng.randf_range(30.0, 46.0)
		_:
			if a.species in BANK:
				for i in 10:
					if h > -0.25 and h < 0.7: break
					p += Vector3(_rng.randf_range(-8, 8), 0, _rng.randf_range(-8, 8))
					h = world.ground(p)
				if h < -0.6 or h > 1.2: return null
			elif h < 0.05: return null
			p.y = maxf(h, 0.0)
	if unseen and _in_view(p, clampf(1.8 * pow(kind.kg / 12.0, 0.333), 0.05, 4.0)): return null
	eco.hold(a.id)
	var n := Actor.new()
	enter(n, eco, a, p, life)
	return n

## A leap or a flight is not saved. Whoever was in the air goes on to a branch, and does not sleep there.
func land(n: Actor) -> void:
	if n.life != Life.PERCH or CLIMBERS.has(n.a.species): return
	for t: Dictionary in world.trees_near(n.pos, 9.0): for q: Vector3 in t.perches: if n.pos.distance_to(t.off + q) < 0.6: return
	var to := _perch(n.pos, 16.0, n.a.species)
	if to != Vector3.INF: _set_off(n, to, "")

static func _long(kg: float) -> float: return 0.46 * pow(kg, 0.333)       # metres, for something shaped to swim

## Gives a held animal its body at p.
func enter(n: Actor, eco: Ecosystem, a: Dictionary, p: Vector3, life: Life) -> void:
	var kind := eco.kind_of(a)
	n.id = a.id
	n.eco = eco
	n.a = a
	n.s = web.species[a.species]
	n.kind = kind
	n.life = life
	n.pos = p
	n.yaw = _rng.randf() * TAU
	var grown := clampf(pow(eco.mass(a) / (kind.kg * a.size), 0.333), 0.6, 1.0)
	n.body = AnimalBody.make(a.kind, a, grown)
	add_child(n.body)
	var top: float = n.body.length
	var limbed := n.body.plan != AnimalBody.Plan.SNAKE
	# real top speeds grow with size, then level off
	n.fast = clampf(3.2 + 5.2 * pow(kind.kg, 0.22), 1.0, 13.0) if limbed else clampf(top * 1.1, 0.8, 2.6)
	if web.species[a.species].group == "reptile" and limbed: n.fast = clampf(n.fast * 0.45, 0.4, 5.0)
	if a.species in ["tortoise", "turtle"]: n.fast = 0.35
	elif a.species == "sloth": n.fast = 0.25
	elif a.species == "toad": n.fast = 1.2
	elif life == Life.SWIM: n.fast = clampf(top * 4.0, 0.6, 7.0)
	n.slow = clampf(minf(n.fast * 0.16, top * clampf(0.95 * pow(top, -0.35), 0.9, 2.8)), 0.05, 1.3)      # small ones take more steps for their length
	if a.species in ["tortoise", "turtle"]: n.slow = 0.14
	n.brain = AnimalBrain.new(hash([a.id, "mind"]), {"run": n.fast, "walk": n.slow, "boldness": a.boldness, "quick": a.quick, "hunter": false})
	n.brain.hunger = 1.0 - a.energy
	n.think = _rng.randf() * 0.4
	n.rest = _rng.randf_range(2.0, 7.0)
	actors.append(n)
	_place(n, 0.0)

func _leave(n: Actor) -> void:
	_let_go_nest(n)
	n.eco.release(n.id)
	n.body.queue_free()
	actors.erase(n)

func leave_all() -> void:
	_followers.clear()
	_replace_after = 0.0
	for n: Actor in actors.duplicate(): _leave(n)

func _perch(p: Vector3, r: float, sp: String, from := Vector3.INF) -> Vector3:
	var best := Vector3.INF
	var score := -INF
	for t: Dictionary in world.trees_near(p, r):
		for q: Vector3 in t.perches:
			var at: Vector3 = t.off + q
			if from != Vector3.INF and at.distance_squared_to(from) < 1.44: continue
			var above := at.y - maxf(world.ground(at), 0.0)
			if above < 0.9 or above > 17.0 and sp != "howler": continue
			var v := _rng.randf() * 1.5 - absf(above - 4.5) * 0.08
			if v > score:
				score = v
				best = at
	return best

# ------------------------------------------------------------------ one animal, one moment

func _live(n: Actor, dt: float) -> void:
	n.cool = maxf(0.0, n.cool - dt)
	if n.bleed > 0.0:
		n.bleed -= dt
		n.eco.hurt(n.id, dt * 0.006, "blood loss")
		if not n.eco.animals.has(n.id): return
	if n.pinned > 0.0:
		n.pinned = maxf(0.0, n.pinned - dt)
		n.vel = Vector3.ZERO
		_place(n, dt)
		return
	n.think -= dt
	if n.think <= 0.0:
		n.think = _rng.randf_range(0.28, 0.45)
		_sense(n)
	var to := Vector2.ZERO
	var dist := 1e9
	var at: Variant = _where(n.other)
	if at != null:
		var d: Vector3 = at - n.pos
		dist = d.length()
		to = Vector2(d.x, d.z).normalized()
		if to == Vector2.ZERO: to = Vector2(-sin(n.yaw), -cos(n.yaw))      # right above it is still a way to go
	else: n.sig = 0.0
	n.brain.hunger = 1.0 - n.a.energy
	n.brain.body.hunter = n.hunting
	_nap(n, dt)
	if not n.asleep:
		_together(n)
		if n.life in [Life.GROUND, Life.SWIM]: _go_for(n, dt)
	var act := n.brain.step(dt, n.sig * (0.55 if n.asleep else 1.0), to, dist)
	if n.asleep and n.brain.state == AnimalBrain.CALM: act.speed = 0.0
	if n.feeding > 0.0:
		n.feeding -= dt
		if n.brain.state == AnimalBrain.FLEE: n.feeding = 0.0
		else: act.speed = 0.0
	match n.life:
		Life.GROUND: _on_ground(n, dt, act)
		Life.PERCH: _in_trees(n, dt)
		Life.SOAR: _in_sky(n, dt)
		Life.SWIM: _in_water(n, dt, act)
	if n.hunting and n.brain.state == AnimalBrain.CHARGE and n.cool <= 0.0: _try_catch(n, dist)
	_graze(n, dt)
	_place(n, dt)

## Every animal has its hours. In the quiet ones it lies down, and wakes again if something comes.
func _nap(n: Actor, dt: float) -> void:
	if n.brain.state != AnimalBrain.CALM or n.bleed > 0.0:
		n.asleep = false
		n.nap = maxf(n.nap, 12.0)
		return
	n.nap -= dt
	if n.nap > 0.0: return
	n.nap = _rng.randf_range(6.0, 18.0)
	if n.life == Life.SOAR or n.goal != Vector3.INF or n.deed == "hover" or not n.path.is_empty(): return       # nobody falls asleep on the way to a branch
	var lively := n.eco.liveliness(n.a, hour)
	# hunger keeps an animal on its feet
	n.asleep = n.feeding <= 0.0 and _rng.randf() > lively * 1.3 + maxf(0.0, 0.35 - n.a.energy) * 1.5
	if n.asleep: n.spot = Vector3.INF

## A herd keeps together, and the fear of one is the fear of all.
func _together(n: Actor) -> void:
	if n.lead == null: return
	if n.lead not in actors:          # another one goes first now
		var old := n.lead
		var next: Actor = null
		for o: Actor in actors:
			if o.lead != old: continue
			if next == null: next = o; o.lead = null
			else: o.lead = next
		return
	var off := n.lead.pos - n.pos
	var d := off.length()
	if d < 22.0 and n.lead.brain.state == AnimalBrain.FLEE and n.brain.state != AnimalBrain.FLEE and n.brain.alarm < 0.85:
		n.brain.alarm = 0.9
		n.brain._start_flee(Vector2(-n.lead.vel.x, -n.lead.vel.z).normalized())
	elif d < 22.0 and n.brain.state == AnimalBrain.FLEE and n.brain.alarm > 0.8 and n.lead.brain.state in [AnimalBrain.CALM, AnimalBrain.ALERT]:
		n.lead.brain.alarm = 0.9
		n.lead.brain._start_flee(Vector2(-n.vel.x, -n.vel.z).normalized())
	if n.brain.state != AnimalBrain.CALM: return
	var room := 1.2 + n.body.length * 3.0
	if n.life in [Life.GROUND, Life.SWIM]:
		if d > room and d < 60.0:
			n.brain._dir = Vector2(off.x, off.z).normalized()
			n.brain._moving = true
			n.brain._timer = 0.5
			n.spot = Vector3.INF
		elif n.life == Life.SWIM: n.brain._dir = n.brain._dir.slerp(Vector2(-sin(n.lead.yaw), -cos(n.lead.yaw)), 0.04)     # a school turns as one

## The nearest dead body that this animal would eat and can reach. A big hunter beside it keeps others away.
func _find_remains(n: Actor, far: float) -> Dictionary:
	if n.a.energy > 0.85: return {}
	var likes := not web.link(n.a.species, "carrion").is_empty()
	var best := {}
	for c: Dictionary in carcasses:
		if not likes and c.by != n.id: continue          # a hunter comes back to its own kill
		var d := Vector2(c.pos.x - n.pos.x, c.pos.z - n.pos.z).length()
		if d > far or c.body.dead < 1.0 or not _still_there(c): continue
		if (world.ground(c.pos) < -0.3) != (n.life == Life.SWIM): continue
		far = d
		best = c
	return best

func _still_there(c: Dictionary) -> bool:
	return meat(c) and c in carcasses and not (player.on and player.mass > 5.0 and player.pos.distance_to(c.pos) < 8.0)

func _eat_remains(n: Actor) -> void:
	var c: Dictionary = n.remains
	c.kg -= n.eco.eat_remains(n.id, c.kg, c.species, 0.6 if c.by == n.id else 0.35, c.eco)
	n.feeding = _rng.randf_range(7.0, 13.0)
	if not c.get("tasted", {}).has(n.id):
		if not c.has("tasted"): c["tasted"] = {}
		c.tasted[n.id] = true
		n.eco.taste(n.id, c.kind)

## A calm animal does not only wander: it goes to remains, to drink, or to what falls from the trees.
func _go_for(n: Actor, dt: float) -> void:
	if n.brain.state != AnimalBrain.CALM:
		n.spot = Vector3.INF
		return
	if n.feeding > 0.0: return
	if n.spot == Vector3.INF:
		n.idle -= dt
		if n.idle > 0.0: return
		n.idle = _rng.randf_range(9.0, 26.0)
		n.deed = ""
		n.remains = _find_remains(n, 45.0)
		if not n.remains.is_empty():
			n.spot = n.remains.pos
			n.deed = "remains"
			n.idle = 40.0
			return
		if n.lead != null or n.life == Life.SWIM: return
		if _rng.randf() < 0.5:
			for i in 24:
				var q := n.pos + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * (3.0 + i * 1.4)
				if world.ground(q) < -0.05: n.spot = q; n.deed = "drink"; break
		if n.spot == Vector3.INF and web.eats(n.a.species).any(func(l: Dictionary) -> bool: return l.food in ["fruit", "treefruit", "flowers", "leaves"]):
			var trees := world.trees_near(n.pos, 24.0)
			if not trees.is_empty():
				n.spot = trees[_rng.randi() % trees.size()].at + Vector3(_rng.randf_range(-3, 3), 0, _rng.randf_range(-3, 3))
				n.deed = "fruit"
		n.idle = 30.0
		return
	n.idle -= dt
	var to := n.spot - n.pos
	to.y = 0.0
	if n.deed == "remains":
		if not _still_there(n.remains):
			n.spot = Vector3.INF
			return
		if to.length() < 0.4 + n.body.length * 0.5 + n.remains.body.length * 0.35:
			n.spot = Vector3.INF
			n.yaw = lerp_angle(n.yaw, atan2(-to.x, -to.z), 0.6)
			n.idle = 1.0             # it comes back for more while it is hungry
			_eat_remains(n)
			return
	var ahead := n.pos + to.normalized() * (n.body.length * 0.5 + 0.35)
	if (n.deed == "drink" and world.ground(ahead) < 0.06) or (n.deed == "fruit" and to.length() < 1.6 + n.body.length):
		n.spot = Vector3.INF
		n.feeding = _rng.randf_range(5.0, 11.0)
		n.yaw = lerp_angle(n.yaw, atan2(-to.x, -to.z), 0.6)
		if n.deed == "fruit" and n.a.energy < 0.92:
			for l: Dictionary in web.eats(n.a.species): if l.food in ["fruit", "treefruit", "flowers", "leaves"] and n.eco.pools.has(l.food) and n.eco.eat_pool(n.id, l.food): break
		return
	if n.idle <= 0.0:                # it cannot get there
		n.spot = Vector3.INF
		return
	n.brain._dir = Vector2(to.x, to.z).normalized()
	n.brain._moving = true
	n.brain._timer = 0.4

func _where(o: Variant) -> Variant:
	if o == null: return null
	if o is String: return player.pos if player.on else null
	return o.pos if o in actors else null

## Within a few steps, stillness and camouflage fail. Solid cover still works.
static func close_range(length: float) -> float:
	return clampf(1.0 + length * 0.55, 1.1, 2.5)

## Looks, listens and smells for whoever matters most: danger first, then food.
func _sense(n: Actor) -> void:
	var danger := 0.0
	var food := 0.0
	var foe: Variant = null
	var meal: Variant = null
	var all: Array = actors.duplicate()
	if player.on: all.append("player")
	for o: Variant in all:
		if o is Actor and o == n: continue
		var me := o is String
		var p: Vector3 = player.pos if me else o.pos
		var d := n.pos.distance_to(p)
		if d > 34.0: continue
		var sp: String = player.species if me else o.a.species
		var fear := sp != "flies" and not web.link(sp, n.a.species).is_empty() and not web.has_trait(sp, "parasite")
		var want := not web.link(n.a.species, sp).is_empty()
		if not fear and not want: continue
		if me and want and not n.eco.can_eat(n.id, player.id) and n.eco.animals.has(player.id): want = false
		if not me:
			if fear: fear = n.eco.may_eat(o.a, n.a)
			if want: want = n.eco.may_eat(n.a, o.a)
		var v: float = player.speed if me else o.vel.length()
		var big: float = clampf(player.length if me else o.body.length, 0.05, 2.5)
		var cover: float = player.cover if me else 0.15
		var eyes := n.pos + Vector3.UP * (n.body.length * 0.3 + 0.1)
		var target := p + Vector3.UP * (float(player.get("eye", 0.25)) if me else 0.25)
		var beside := me and want and d <= close_range(n.body.length)
		var sees := world.clear_way(eyes, target) if beside else world.clear_view(eyes, target)
		var lit := light
		if n.s.active == "night": lit = maxf(light, 0.75)
		var got := Detection.sight(d / sqrt(big), lit, 0.18 + v * 0.45, cover, sees)
		got = maxf(got, Detection.sound(d, (1.5 + v * v * 0.42 * (player.loud if me else 1.0)) * (1.0 - 0.55 * forest.weather.rain)))     # rain drowns out steps
		var wind: Vector2 = forest.weather.wind
		got = maxf(got, Detection.scent(d, wind.normalized().dot(Vector2(n.pos.x - p.x, n.pos.z - p.z).normalized())))
		if me and want:
			if beside and sees:
				got = 1.0
			elif cover > 0.6:
				# In cover a faint sound or a trace of scent is not a precise target.
				got *= 1.0 - 0.85 * cover
				if got <= 0.12 or (beside and not sees): want = false
		if fear and got > danger: danger = got; foe = o
		if want and got * web.link(n.a.species, sp).pref > food: food = got; meal = o
	n.hunting = meal != null and danger < 0.25 and n.a.energy < 0.85
	n.other = meal if n.hunting else foe
	n.sig = food if n.hunting else danger

func _on_ground(n: Actor, dt: float, act: Dictionary) -> void:
	var want: float = act.speed
	var dir := Vector2(act.dir)
	n.detour -= dt
	if n.detour > 0.0 and want > 0.01: dir = n.brain._dir
	if want > 0.01:
		# do not walk into a river unless at home there
		var ahead := n.pos + Vector3(dir.x, 0, dir.y) * (1.0 + want * 0.4)
		if world.ground(ahead) < -0.15 and n.a.species not in BANK and n.brain.state != AnimalBrain.FLEE:
			for k: float in [0.7, -0.7, 1.4, -1.4, 2.4, -2.4]:
				var alt := dir.rotated(k)
				if world.ground(n.pos + Vector3(alt.x, 0, alt.y) * (1.0 + want * 0.4)) > -0.1:
					dir = alt
					break
			n.brain._dir = dir
	var goal := atan2(-dir.x, -dir.y)
	var diff := angle_difference(n.yaw, goal)
	if want > 0.02: n.yaw += clampf(diff, -dt * 7.0, dt * 7.0)
	n.body.turn = lerpf(n.body.turn, clampf(diff, -1.0, 1.0) if want > 0.02 else 0.0, minf(1.0, dt * 6.0))
	var v := n.vel.length()
	v = move_toward(v, want * (0.35 + 0.65 * maxf(0.0, cos(diff))), dt * (n.fast * 2.2 if want > v else n.fast * 3.5))
	var fwd := Vector3(-sin(n.yaw), 0, -cos(n.yaw))
	n.vel = fwd * v
	var to := n.pos + n.vel * dt
	var was := n.pos
	var tall := n.body._height * n.body.size
	n.pos = world.walk(was, to, n.body.length * 0.14, maxf(tall * 0.9, 0.10))
	var gone := Vector2(n.pos.x - was.x, n.pos.z - was.z)
	if want > 0.03 and gone.length() < want * dt * 0.16:
		n.blocked += dt
		if n.blocked > 0.85:
			n.spot = Vector3.INF
			n.idle = 3.0
			n.detour = 1.4
			n.blocked = 0.0
			n.brain._dir = dir.rotated(2.15 if n.id % 2 == 0 else -2.15)
			n.brain._timer = n.detour
			n.brain._moving = true
	else: n.blocked = 0.0
	if n.detour <= 0.0 and v > 0.1 and gone.distance_to(Vector2(to.x - was.x, to.z - was.z)) > v * dt * 0.3:         # go round it, in a curve
		if gone.length() > v * dt * 0.25: n.brain._dir = n.brain._dir.lerp(gone.normalized(), minf(1.0, dt * 8.0)).normalized()
		else: n.brain._dir = n.brain._dir.rotated((4.0 if n.id % 2 == 0 else -4.0) * dt)
	var depth: float = tall * AnimalBody.OARS.get(n.body.shape, 0.55)
	if n.level == INF or absf(was.y - n.level) > n.body.length + 0.3:
		n.level = was.y
		n.rate = 0.0
	var foot := world.tread(was, n.level, n.pos, n.rate, fwd, n.body.length * 0.45 + v * 0.10, depth, dt)
	n.level = foot[0]; n.rate = foot[1]
	n.pos.y = n.level
	var swim := world.soil(n.pos) < -depth
	n.body.afloat = move_toward(n.body.afloat, 1.0 if swim else 0.0, dt * 2.0)
	n.body.crouch = move_toward(n.body.crouch, 1.0 if n.brain.state == AnimalBrain.STALK else (0.9 if n.asleep else (0.35 if n.brain.state == AnimalBrain.ALERT and n.a.boldness < 0.4 else 0.0)), dt * 2.5)
	if n.body.plan == AnimalBody.Plan.HOPPER and v > 0.05:
		n.body.air = maxf(0.0, sin(n.body._phase * TAU))
		n.pos.y += n.body.air * n.body.length * 0.9
	else: n.body.air = 0.0
	var up := world.slope(n.pos, clampf(n.body.length * 0.4, 0.05, 0.9)) if not swim else Vector3.UP
	if up.y < 0.8: up = Vector3.UP.lerp(up, 0.55).normalized()        # it climbs over a log, it does not stand on its tail
	n.up = n.up.lerp(up, minf(1.0, dt * 8.0)).normalized()

## An adult visits the same clutch between foraging trips. Slots belong to one
## bird at a time. Its death, departure or an unloaded tree frees the slot.
func _let_go_nest(n: Actor) -> void:
	if n.nest == null: return
	if n.nest.attached: n.nest.tend(0.0)
	n.nest.owner = 0
	n.nest = null
	n.deed = ""

func _visit_nest(n: Actor) -> Vector3:
	if n.idle > 0.0 or n.brain.state != AnimalBrain.CALM or n.hunting or n.feeding > 0.0: return Vector3.INF
	if n.s.group != "bird" or n.a.age <= n.s.lifespan_days * 0.1: return Vector3.INF
	if n.nest == null:
		n.nest = world.nests.claim(n.a.species, n.a.kind, n.id, n.pos)
		if n.nest == null: return Vector3.INF
	var target := n.nest.rim()
	if n.pos.distance_to(target) < 1.2: return Vector3.INF
	# Use the exposed side, not the trunk, for the final approach to a cavity.
	if n.nest.style == "hollow":
		var approach := target + n.nest.shell.basis.z.normalized() * 1.6 + Vector3.UP * 0.3
		if approach.distance_to(n.pos) > 1.2:
			n.deed = "approach"
			return approach
	n.deed = "nest"
	return target

func _land_at_nest(n: Actor) -> void:
	if n.brain.state != AnimalBrain.CALM:
		n.deed = ""
		return
	if n.deed == "approach":
		_set_off(n, n.nest.rim(), "nest")
		return
	n.deed = "brood"
	n.rest = 3.5 + n.a.coat * 2.5
	n.idle = n.rest + 6.0 + n.a.coat * 4.0

## Birds, bats, monkeys and tree frogs: rest on a branch, then fly or leap to another.
func _in_trees(n: Actor, dt: float) -> void:
	n.rest -= dt
	if CLIMBERS.has(n.a.species):
		_climb(n, dt)
		return
	var flies: bool = n.a.species in FLYERS
	n.idle -= dt
	if n.goal == Vector3.INF and n.s.group == "bird":
		n.body.glide = 0.0
		n.body.landing = 0.0
		n.body.turn = 0.0
		if n.deed in ["hover", "peck"]:
			if n.feeding <= 0.0 or n.brain.state == AnimalBrain.FLEE:
				_set_off(n, n.from, "")
			else:
				n.vel = Vector3.ZERO
				n.body.flying = n.deed == "hover"
				return
	if n.nest != null:
		if not n.nest.attached or n.nest.stage == "empty" or n.nest.rim().distance_to(n.pos) > 45.0:
			if n.deed in ["nest", "approach"]:
				var other := _perch(n.pos, 16.0, n.a.species, n.pos)
				if other != Vector3.INF: _set_off(n, other, "")
			_let_go_nest(n)
		elif n.deed == "brood":
			if n.rest <= 0.0 or n.brain.state != AnimalBrain.CALM:
				n.nest.tend(0.0)
				n.deed = ""
			else:
				var to := n.nest.centre() - n.pos
				n.yaw = lerp_angle(n.yaw, atan2(-to.x, -to.z), minf(1.0, dt * 5.0))
				n.nest.tend(0.5 + 0.5 * sin(n.rest * 5.0))
	if n.goal == Vector3.INF:
		n.vel = Vector3.ZERO
		if n.brain.state == AnimalBrain.FLEE: n.rest = minf(n.rest, 0.4)
		# a hunting owl or cat drops from its branch onto prey on the ground
		var at: Variant = _where(n.other) if n.hunting and n.cool <= 0.0 and n.brain.state in [AnimalBrain.STALK, AnimalBrain.CHARGE] else null
		if at != null and at.distance_to(n.pos) < (20.0 if flies else 6.0) and at.y > -0.1:
			n.goal = at + Vector3(0, n.body.length * 0.2, 0)
			n.from = n.pos
			n.trip = 0.0
			n.rest = 3.0
			return
		if n.hunting and _where(n.other) != null and _where(n.other).distance_to(n.pos) < 2.0 + n.body.length: n.rest = maxf(n.rest, 1.0)     # it holds on, and strikes again
		if n.rest <= 0.0 and not n.asleep:
			var reach := 26.0 if flies else 7.0
			var q := _visit_nest(n)
			if q == Vector3.INF and n.s.group == "bird": q = BirdForaging.choose(world, n)
			if q == Vector3.INF:
				# Between visits stay in reach of the nest unless fleeing.
				if n.nest != null and n.brain.state == AnimalBrain.CALM: reach = 13.0
				q = _perch(n.pos + Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)) * reach * 0.6, reach, n.a.species, n.pos)
			n.rest = _rng.randf_range(3.0, 9.0) if n.brain.state != AnimalBrain.FLEE else 1.5
			if q == Vector3.INF: n.rest = 1.25
			if q != Vector3.INF and q.distance_to(n.pos) > 1.2:
				n.goal = q
				n.from = n.pos
				n.trip = 0.0
	else:
		_travel(n, dt, clampf(3.0 + n.body.length * 7.0, 3.5, 9.0), 0.10 if flies else 0.16, flies)
		if n.goal == Vector3.INF:
			if n.deed in ["nest", "approach"]: _land_at_nest(n)
			elif n.deed == "forage": BirdForaging.arrive(n)
	n.body.flying = flies and (n.goal != Vector3.INF or n.deed == "hover")
	n.body.air = move_toward(n.body.air, 1.0 if not flies and n.goal != Vector3.INF else 0.0, dt * 5.0)

## Along the branch to the trunk, up or down it, and out on another branch.
func _climb(n: Actor, dt: float) -> void:
	n.body.flying = false
	var hurry := n.brain.state in [AnimalBrain.FLEE, AnimalBrain.CHARGE]
	if n.path.is_empty():
		n.vel = Vector3.ZERO
		if hurry: n.rest = minf(n.rest, 0.5)
		if n.rest > 0.0 or n.asleep or n.feeding > 0.0: return
		n.rest = _rng.randf_range(4.0, 16.0)
		n.path = _way_up(n)
		return
	var left: float = CLIMBERS[n.a.species] * (2.2 if hurry else 1.0) * dt
	var was := n.pos
	while left > 0.0 and not n.path.is_empty():
		var to: Vector3 = n.path[0] - n.pos
		if to.length() <= left:
			n.pos = n.path.pop_front()
			left -= to.length()
		else:
			n.pos += to.normalized() * left
			left = 0.0
	n.vel = (n.pos - was) / maxf(dt, 0.001)
	if Vector2(n.vel.x, n.vel.z).length() > 0.02: n.yaw = lerp_angle(n.yaw, atan2(-n.vel.x, -n.vel.z), minf(1.0, dt * 3.0))
	n.body.turn = 0.0

func _way_up(n: Actor) -> Array:
	var mine := {}
	var near := 1.5
	var trees := world.trees_near(n.pos, 9.0)
	for t: Dictionary in trees:
		for q: Vector3 in t.perches:
			var d := n.pos.distance_to(t.off + q)
			if d < near: near = d; mine = t
	if mine.is_empty():            # between two branches, as a save may have left it: the nearest trunk is its own
		near = INF
		for t: Dictionary in trees:
			var d := Vector2(t.at.x - n.pos.x, t.at.z - n.pos.z).length()
			if d < near and not t.perches.is_empty(): near = d; mine = t
	if mine.is_empty(): return []
	var on := func(y: float, toward: Vector3) -> Vector3:
		var way := Vector3(toward.x - mine.at.x, 0, toward.z - mine.at.z).normalized()
		return Vector3(mine.at.x, y, mine.at.z) + way * mine.r
	var goals := []
	for q: Vector3 in mine.perches:
		var at: Vector3 = mine.off + q
		if at.distance_to(n.pos) > 0.6 and at.y - world.ground(at) < 17.0: goals.append(at)
	if goals.is_empty():           # a tree with one branch: down the trunk a little, and back another time
		return [on.call(n.pos.y - 0.2, n.pos), on.call(maxf(n.pos.y - _rng.randf_range(0.8, 2.0), world.ground(mine.at) + 1.0), n.pos), on.call(n.pos.y - 0.2, n.pos), n.pos]
	var goal: Vector3 = goals[_rng.randi() % goals.size()]
	return [on.call(n.pos.y - 0.2, n.pos), on.call(goal.y - 0.2, goal), goal]

func _set_off(n: Actor, to: Vector3, deed: String) -> void:
	n.goal = to
	n.from = n.pos
	n.trip = 0.0
	n.deed = deed

## Along the way to n.goal, by air.
func _travel(n: Actor, dt: float, v: float, high: float, flies: bool) -> void:
	var d := n.from.distance_to(n.goal)
	n.trip = minf(1.0, n.trip + dt * v / maxf(1.0, d))
	var arc := sin(n.trip * PI) * d * high
	var next := n.from.lerp(n.goal, smoothstep(0.0, 1.0, n.trip) if flies else n.trip) + Vector3(0, arc, 0)
	if n.s.group == "bird":
		# A shallow, curved approach. Beat on takeoff, spread in the middle
		# of a long crossing and put the feet down before touching wood.
		var crossing := smoothstep(0.12, 0.35, n.trip) * (1.0 - smoothstep(0.66, 0.88, n.trip))
		n.body.glide = 0.0 if n.a.species == "hummingbird" else crossing * smoothstep(3.0, 9.0, d)
		n.body.landing = smoothstep(0.76, 0.97, n.trip) if n.deed != "forage" or n.a.species not in ["hummingbird","kingfisher"] else 0.0
		var side := (n.goal - n.from).cross(Vector3.UP).normalized()
		next += side * (n.a.coat - 0.5) * minf(d * 0.32, 3.0) * sin(PI * n.trip)
	n.vel = (next - n.pos) / maxf(dt, 0.001)
	n.pos = next
	if Vector2(n.vel.x, n.vel.z).length() > 0.1:
		var goal := atan2(-n.vel.x, -n.vel.z)
		n.body.turn = clampf(angle_difference(n.yaw, goal), -1.0, 1.0)
		n.yaw = lerp_angle(n.yaw, goal, minf(1.0, dt * 5.0))
	if n.trip >= 1.0: n.goal = Vector3.INF

## Vultures circle by day, come down to remains, and spend the night in a tree.
func _in_sky(n: Actor, dt: float) -> void:
	n.rest -= dt
	if n.goal != Vector3.INF:
		_travel(n, dt, 9.0, 0.0, true)
		n.body.flying = n.goal != Vector3.INF
		return
	var floor_ := maxf(world.ground(n.pos), 0.0)
	var busy := n.eco.liveliness(n.a, hour)
	if n.pos.y < floor_ + 20.0:                  # it sits: at its meal, or in a tree for the night
		n.vel = Vector3.ZERO
		n.body.flying = false
		n.body.turn = 0.0
		if n.deed == "roost" and busy < 0.35: return
		if n.deed == "remains" and _still_there(n.remains):
			if n.feeding > 0.0: return
			if n.a.energy < 0.95:
				_eat_remains(n)
				return
		n.feeding = 0.0
		_set_off(n, Vector3(n.pos.x, floor_ + _rng.randf_range(30.0, 42.0), n.pos.z) + Vector3(-sin(n.yaw), 0, -cos(n.yaw)) * 45.0, "")
		return
	if n.rest <= 0.0:
		n.rest = _rng.randf_range(2.0, 6.0)
		n.remains = _find_remains(n, 120.0) if busy > 0.25 else {}
		if not n.remains.is_empty():
			var side: Vector3 = Vector3(n.pos.x - n.remains.pos.x, 0, n.pos.z - n.remains.pos.z).normalized() * (0.5 + n.remains.body.length * 0.4)
			var at: Vector3 = n.remains.pos + side.rotated(Vector3.UP, _rng.randf_range(-1.0, 1.0))
			at.y = world.ground(at)
			_set_off(n, at, "remains")
			return
		if busy < 0.2:
			var q := _perch(n.pos, 30.0, n.a.species)
			if q != Vector3.INF:
				_set_off(n, q, "roost")
				return
	n.yaw += dt * (0.16 + 0.10 * sin(n.body._time * 0.2 + n.a.coat * 6.0))
	n.body.turn = 0.5
	n.vel = Vector3(-sin(n.yaw), sin(n.body._time * 0.15) * 0.05, -cos(n.yaw)) * 8.5
	n.pos += n.vel * dt
	n.body.flying = true
	n.body.glide = 1.0
	n.body.landing = 0.0
	if n.body._fold > 0.5: n.body._fold = 0.0

func _in_water(n: Actor, dt: float, act: Dictionary) -> void:
	var want := maxf(act.speed, n.slow * 0.6) if not n.asleep else n.slow * 0.12
	var dir := Vector2(act.dir)
	var flow := world.river.at(n.pos) if n.tick % 6 == 0 else n.flow
	n.flow = flow
	if n.brain.state == AnimalBrain.CALM and act.speed <= n.slow * 0.6 and flow.length() > 0.08 and n.lead == null and n.spot == Vector3.INF:
		dir = -flow.normalized()             # a resting fish turns its nose into the current and holds its place
		want = n.slow * 0.05
	var keel := maxf(0.4, n.body.length * 0.28)
	if world.ground(n.pos + Vector3(dir.x, 0, dir.y) * (0.8 + want * 0.5)) > -keel:   # turn before the bank
		dir = dir.rotated(1.2 if n.id % 2 == 0 else -1.2)
		n.brain._dir = dir
	var here := world.ground(n.pos)
	if here > -keel - 0.05:                              # the water falls: away to where it is deeper
		var down := world.slope(n.pos, 1.0)
		if Vector2(down.x, down.z).length() > 0.02:
			dir = Vector2(down.x, down.z).normalized()
			n.brain._dir = dir
			want = maxf(want, n.slow)
	if here > -0.12: n.eco.hurt(n.id, dt * 0.02, "the dry season")
	var diff := angle_difference(n.yaw, atan2(-dir.x, -dir.y))
	n.yaw += clampf(diff, -dt * 3.5, dt * 3.5)
	n.body.turn = clampf(diff, -1.0, 1.0)
	var v := move_toward(n.vel.length(), want, dt * n.fast * 2.0)
	n.vel = Vector3(-sin(n.yaw), 0, -cos(n.yaw)) * v
	var next := n.pos + (n.vel + Vector3(flow.x, 0, flow.y) * (0.0 if want < n.slow * 0.1 else 0.3)) * dt
	if world.ground(next) < -0.3 or world.ground(next) < here: n.pos = next
	else: n.vel *= 0.2
	var deep := world.ground(n.pos)
	var mid := lerpf(deep + n.body.length * 0.12 + 0.04, -0.10 - n.body.length * 0.05, 0.5 + 0.4 * sin(n.body._time * 0.12 + n.a.coat * 9.0))
	n.pos.y = lerpf(n.pos.y, maxf(mid, deep + 0.05), minf(1.0, dt))

## Calm plant and insect eaters really eat from the forest around them.
func _graze(n: Actor, _dt: float) -> void:
	if n.deed == "brood":
		# Lean in to tend the brood. No food is manufactured in a nest.
		n.body.feed = move_toward(n.body.feed, 0.42 + 0.22 * sin(n.rest * 5.0), _dt * 1.8)
		return
	if not BirdForaging.HABITS.has(n.a.species) and n.life != Life.SOAR and n.feeding <= 0.0 and not n.asleep and n.brain.state == AnimalBrain.CALM and n.cool <= 0.0 and n.a.energy < 0.92 and n.goal == Vector3.INF:
		var foods := []
		for l: Dictionary in web.eats(n.a.species):
			if n.eco.pools.has(l.food) and l.food != "carrion" and n.eco.biomass(l.food) > 0.05: foods.append(l.food)     # remains lie where you can see them
		if not foods.is_empty(): n.cool = _rng.randf_range(4.0, 11.0)      # an animal that only hunts does not wait for this
		if not foods.is_empty() and n.eco.eat_pool(n.id, foods[_rng.randi() % foods.size()]): n.feeding = _rng.randf_range(2.0, 5.0)
	n.body.feed = move_toward(n.body.feed, 1.0 if n.feeding > 0.0 else 0.0, 0.05)

func _try_catch(n: Actor, dist: float) -> void:
	var o: Variant = n.other
	var prey_long: float = player.length if o is String else (o.body.length if o is Actor else 0.0)
	n.body.reach = 1.0 if dist < n.body.length + 1.2 else 0.0
	if dist > 0.35 + n.body.length * 0.42 + prey_long * 0.35: return
	n.cool = _rng.randf_range(1.2, 2.4)
	n.body.reach = 0.0
	if "parasite" in n.s.traits:
		if o is Actor and n.eco.drink_blood(n.id, o.id, o.eco):
			n.feeding = n.cool
			n.hunting = false
			n.other = null
			n.brain.alarm = 0.0     # it can settle to feed after the approach
		return
	if o is String:
		happened.emit("attacked", {"by": n, "force": clampf(0.3 * pow(n.eco.mass(n.a) / player.mass, 0.3) * _rng.randf_range(0.8, 1.2), 0.06, 0.95)})
		return
	var prey: Actor = o
	if _rng.randf() < n.eco.attack_risk(n.a.species, prey.a.species) * 0.5:
		n.eco.hurt(n.id, _rng.randf_range(0.1, 0.3), prey.a.species)
	elif _rng.randf() < 0.62 * n.a.quick / prey.a.quick * n.eco.size_ease(n.a, prey.a) and _same_region(n, prey) and n.eco.can_eat(n.id, prey.id) and n.eco.kill(prey.id, n.a.species):
		happened.emit("hunt", {"by": n, "prey": prey})
		_fall(prey, n.id)
		n.remains = carcasses[-1]
		_eat_remains(n)
		n.idle = minf(n.idle, 12.0)          # hungry still: it comes back to its kill
	else: prey.brain.alarm = 1.0

## Prey that stands across a region border belongs, for its last moment, where its hunter lives.
func _same_region(n: Actor, prey: Actor) -> bool:
	if prey.eco != n.eco and prey.eco.animals.has(prey.id):
		n.eco.put_in(prey.eco.take_out(prey.id))
		prey.eco = n.eco
	return true

## The whole body stays, for whoever eats from it. by: the number of the animal that killed it.
func _fall(n: Actor, by := 0) -> void:
	_let_go_nest(n)
	n.body.dead = 0.05
	n.body.flying = false
	if n.life in [Life.PERCH, Life.SOAR]: n.body.basis = Basis(Vector3.UP, n.yaw)       # it climbed or banked: now it lies
	var g := world.ground(n.pos)
	n.pos.y = (maxf(g, minf(n.pos.y, 0.0)) if g < -0.3 else maxf(g, 0.0)) + n.body.length * 0.05
	n.body.position = n.pos
	var kg := n.eco.mass(n.a)
	carcasses.append({"pos": n.pos, "species": n.a.species, "kind": n.a.kind, "kg": kg, "full": kg, "body": n.body, "age": 0.0, "eco": n.eco, "coat": n.a.coat, "own": false, "by": by, "bones": 0.0, "decay": null})
	actors.erase(n)

## The player's bite or pounce.
func struck(n: Actor) -> void: _fall(n, player.id)

## Remains that were already lying here.
func lay_dead(d: Dictionary, at: Vector3, eco: Ecosystem) -> void:
	var body := AnimalBody.make(d.kind, {"coat": LifeState.num(d, "coat", 0.5, 0.0, 1.0), "size": 1.0, "female": false, "id": 1})
	add_child(body)
	body.dead = 0.05
	body.animate(3.0)
	body.position = at
	body.rotation.y = LifeState.num(d, "yaw", 0.0)
	var kg := LifeState.num(d, "kg", 0.0, 0.0, web.kinds[d.kind].kg * 1.4)
	carcasses.append({"pos": at, "species": d.species, "kind": d.kind, "kg": kg, "full": LifeState.num(d, "full", maxf(kg, 0.001), maxf(kg, 0.001), web.kinds[d.kind].kg * 1.4 + 0.001), "by": 0, "bones": LifeState.num(d, "bones", 0.0, 0.0, 100.0), "decay": null, "body": body, "age": LifeState.num(d, "age", 0.0, 0.0), "eco": eco, "coat": LifeState.num(d, "coat", 0.5, 0.0, 1.0), "own": d.get("own") is bool and d.own, "counted": d.get("counted") is bool and d.counted})

func forget_dead() -> void:
	for c: Dictionary in carcasses:
		c.body.queue_free()
		if c.decay != null: c.decay.queue_free()
	carcasses.clear()

## Is there still something to eat on it?
static func meat(c: Dictionary) -> bool: return c.kg > float(c.full) * 0.03

const BONES := 70.0                ## seconds that clean bones lie before the ground has them
const MANY := 16                   ## more bodies than this, and the oldest are finished faster

## Flies find a body at once, beetles, ants and fungi follow. In some minutes only bones are left, and
## then they too go back into the soil. Everything a body was made of is somewhere in the forest again.
func _rot(c: Dictionary, dt: float) -> void:
	c.age += dt
	if c.body.dead < 1.0: c.body.animate(dt)
	var bed := world.ground(c.pos)
	var wet := bed < -0.3
	if wet and c.pos.y > bed + 0.10:             # the river takes a floating body along
		var f := world.river.at(c.pos) * 0.8 * dt
		var to: Vector3 = c.pos + Vector3(f.x, 0, f.y)
		if world.ground(to) < -0.3:
			c.pos = to
			c.body.position = Vector3(to.x, c.body.position.y, to.z)
	if wet and c.age < 40.0 and c.pos.y < 0.0:                 # what dies under water rises slowly
		c.pos.y = minf(0.0, c.pos.y + dt * 0.10)
		c.body.position.y = c.pos.y
	if wet and c.age > 40.0 and c.pos.y > bed + 0.06:          # it floats for a while, then sinks
		c.pos.y = maxf(bed + 0.05, c.pos.y - dt * 0.12)
		c.body.position.y = c.pos.y
	if c.pos.y < bed:                            # the water has gone from under it
		c.pos.y = bed + 0.01
		c.body.position.y = c.pos.y
	if c.decay == null and c.age > 4.0:
		c.decay = Decay.new()
		add_child(c.decay)
		c.decay.setup(c.body, wet)
	var gone: float = 1.0 - clampf(c.kg / float(c.full), 0.0, 1.0)
	if meat(c):
		if c.age > 25.0:
			var time := clampf(230.0 * pow(float(c.full), 0.12), 120.0, 420.0) * lerpf(1.25, 0.8, float(forest.weather.get("wet", 0.5)))
			if carcasses.size() > MANY and c == carcasses[0]: time *= 0.2
			var kg := minf(c.kg, c.full * dt / time)
			c.kg -= kg
			c.eco.decompose(kg, wet)
	else:
		if c.kg > 0.0: c.eco.decompose(c.kg, wet)
		c.kg = 0.0
		c.bones += dt
	if c.body.dead >= 1.0:
		c.body.scale = Vector3(lerpf(1.0, 0.45, gone), 1.0, 1.0)        # it lies on its side, and sinks in
		c.body.visible = gone < 0.86
		c.body.soil(gone)
	if c.decay != null: c.decay.show_stage(c.pos, c.body.rotation.y, gone, c.bones / BONES)
	if c.bones > BONES:
		c.body.queue_free()
		if c.decay != null: c.decay.queue_free()
		carcasses.erase(c)

func _place(n: Actor, dt: float) -> void:
	var b := n.body
	b.speed = Vector2(n.vel.x, n.vel.z).length()
	b.position = n.pos + Vector3(0, b.stand, 0)
	var fwd := Vector3(-sin(n.yaw), 0, -cos(n.yaw))
	var up := n.up if n.life == Life.GROUND else Vector3.UP
	if n.life == Life.PERCH and n.goal == Vector3.INF and n.a.species in TREE and b.plan == AnimalBody.Plan.LEGS: up = Vector3.UP
	if not n.path.is_empty() and n.vel.length() > 0.02:            # on a trunk its belly is to the wood
		var way := n.vel.normalized()
		b.speed = n.vel.length()
		if absf(way.y) > 0.7: up = Vector3(sin(n.yaw), 0, cos(n.yaw)) * signf(way.y)
		fwd = way
	fwd = (fwd - up * fwd.dot(up)).normalized()
	b.basis = Basis.looking_at(fwd, up)
	if n.s.group == "bird" and b.flying:
		var pitch := clampf(atan2(n.vel.y, maxf(2.0, b.speed)) * 0.54, -0.70, 0.54)
		b.basis = b.basis * Basis(Vector3.RIGHT, pitch)
		if n.life == Life.SOAR: b.basis = b.basis * Basis(Vector3.BACK, 0.35)
	var at: Variant = _where(n.other)
	var aim := Vector2.ZERO
	if at != null and n.brain.state != AnimalBrain.FLEE:
		var l: Vector3 = b.basis.inverse() * (at - n.pos)
		if l.z < 0.5 * absf(l.x): aim = Vector2(clampf(atan2(-l.x, -l.z), -1.1, 1.1), 0.0)
	b.look = b.look.lerp(aim, minf(1.0, dt * 6.0))
	b.hark = INF
	if at != null and n.brain.state != AnimalBrain.CALM and not n.asleep:
		var h: Vector3 = b.basis.inverse() * (at - n.pos)
		b.hark = atan2(-h.x, -h.z)
	b.fear = 1.0 if n.brain.state in [AnimalBrain.FLEE, AnimalBrain.CHARGE] else 0.0

## Everything that moves the top of the water near you: [middle, heading, speed, length, width, how strong].
func wakes(eye: Vector3) -> Array:
	var out := []
	for n: Actor in actors:
		if n.life == Life.PERCH or n.life == Life.SOAR or n.pos.distance_to(eye) > 40.0: continue
		var w := River.wake(world, n.pos, n.yaw, Vector2(n.vel.x, n.vel.z), n.body)
		if not w.is_empty(): out.append(w)
	return out

func nearest(p: Vector3, r: float, filter := Callable()) -> Actor:
	var best: Actor = null
	for n: Actor in actors:
		var d := n.pos.distance_to(p) - n.body.length * 0.3
		if d < r and (not filter.is_valid() or filter.call(n)):
			r = d
			best = n
	return best
