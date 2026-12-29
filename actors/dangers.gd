class_name Dangers
extends Node3D
## What can hurt you although nobody hunts you: branches that break in the wind, a current stronger
## than your legs, and animals that defend themselves when you come too close.

## group: [how close (m, plus half its length), harm to an animal of 10 kg, poison, seconds between]
const DEFEND := {
	"eel": [1.6, 0.34, 0.0, 9.0],
	"stingray": [0.35, 0.22, 0.20, 14.0],
	"viper": [0.55, 0.26, 0.24, 12.0],
	"anteater": [0.8, 0.30, 0.0, 8.0],
	"peccary": [0.9, 0.22, 0.0, 8.0]}

## How grave a danger is.
enum {NEAR = 1, STALKS = 2, ATTACKS = 3}

var game: Game
var around: Array = []             ## what threatens you now: {id, at, level, name, words, far}, the worst first
var _was := {}                     ## how far off each was, to know who comes closer
var stun := 0.0                    ## seconds in which your muscles do not obey
var branches: Array = []           ## {node, at, from, time, big}
var _next := 25.0
var _last := {}
var _tick := 0.0
var _clock := 0.0
var _impact := {}
var _until := 0.0
static var _wood: ArrayMesh

func setup(g: Game) -> void: game = g

## A sudden hit takes precedence over nearby hazards, even between two scans.
func warn(at: Vector3) -> void:
	_impact = {"at": at, "level": ATTACKS}
	_until = _clock + 1.25

## The HUD only needs one bearing. Keep the full list for hearing and simulation.
func warning() -> Dictionary:
	if _clock < _until: return _impact
	return around[0] if not around.is_empty() else {}

func clear() -> void:
	_impact.clear()
	_until = 0.0
	for b: Dictionary in branches: b.node.queue_free()
	branches.clear()
	_last.clear()
	around.clear()
	_was.clear()
	stun = 0.0
	_next = 40.0            # no dice here: a life that is put back must find its luck as it was

func shift(move: Vector3) -> void:
	for b: Dictionary in branches:
		b.at += move
		b.node.position += move
	for d: Dictionary in around: d.at += move
	if _clock < _until: _impact.at += move

func step(dt: float) -> void:
	_clock += dt
	stun = maxf(0.0, stun - dt)
	_branches(dt)
	if not game.alive:
		around.clear()
		return
	_tick -= dt
	if _tick > 0.0: return
	_tick = 0.15
	_defence()
	_current(0.15)
	_watch()

## How near a hunter must come before you feel it: far for a big one, near for a small one.
static func alert(length: float) -> float: return clampf(7.0 + length * 7.0, 8.0, 24.0)

## Who is dangerous to you, where, and how much. A hunter counts when it is after you, or awake and
## coming closer; an animal that only defends itself counts when you are about to come too close.
func _watch() -> void:
	var p := game.player
	var me: Dictionary = p.animal()
	var now := {}
	around = []
	for n: Wildlife.Actor in game.wildlife.actors:
		var far := n.pos.distance_to(p.pos)
		if far > 45.0: continue
		now[n.id] = lerpf(_was.get(n.id, far), far, 0.35)
		var after: bool = n.hunting and n.other is String
		var level := 0
		var words := ""
		if after and n.brain.state == AnimalBrain.CHARGE:
			level = ATTACKS
			words = "%s attacks! Get away!"
		elif after and n.brain.state == AnimalBrain.STALK:
			level = STALKS
			words = "%s: it is stalking you"
		elif not n.asleep and _was.has(n.id) and far < alert(n.body.length) and not game.web.link(n.a.species, p.role).is_empty() and n.eco.may_eat(n.a, me):
			if float(_was[n.id]) - far > 0.04 or far < alert(n.body.length) * 0.5:
				level = NEAR
				words = "%s: dangerous, and near you"
		if level == 0 and DEFEND.has(n.a.species) and not (n.asleep and n.a.species != "stingray") and not (n.a.species == "peccary" and p.r.rank < 3):
			if far < float(DEFEND[n.a.species][0]) + n.body.length * 0.5 + p.body.length * 0.3 + 2.0:
				level = NEAR
				words = "%s: do not go closer"
		if level > 0: around.append({"id": n.id, "at": n.pos, "level": level, "name": n.kind.name, "words": words % n.kind.name, "far": far})
	_was = now
	for b: Dictionary in branches:
		if not b.down and b.at.distance_to(p.pos) < 6.0: around.append({"id": -1, "at": b.at, "level": ATTACKS, "name": "branch", "words": "A branch falls! Get away!", "far": b.at.distance_to(p.pos)})
	around.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.level > y.level or x.level == y.level and x.far < y.far)

func _alive() -> bool: return game.alive and game.eco_of(game.player.id).animals.has(game.player.id)

## A blow means less to a large body.
func _hurt(harm: float, why: String) -> void:
	var p := game.player
	if not _alive(): return
	var e := game.eco_of(p.id)
	harm *= clampf(pow(10.0 / maxf(e.mass(p.animal()), 0.05), 0.22), 0.45, 1.4)
	p.hurt()
	e.hurt(p.id, harm, why)

func _defence() -> void:
	var p := game.player
	for n: Wildlife.Actor in game.wildlife.actors:
		if not DEFEND.has(n.a.species) or n.asleep and n.a.species != "stingray": continue
		var d: Array = DEFEND[n.a.species]
		if n.a.species == "peccary" and (p.r.rank < 3 or n.brain.alarm < 0.3): continue        # they fear hunters, not a rabbit
		if n.pos.distance_to(p.pos) > d[0] + n.body.length * 0.5 + p.body.length * 0.3: continue
		if _clock - float(_last.get(n.id, -99.0)) < d[3] or _clock - float(_last.get(n.a.species, -99.0)) < 2.0: continue
		_last[n.id] = _clock
		_last[n.a.species] = _clock            # a herd does not strike as one
		game.last_attacker = {"group": n.a.species, "name": n.kind.name}
		game.meet(n.a.kind)
		n.body.reach = 1.0
		n.body.create_tween().tween_property(n.body, "reach", 0.0, 0.4).set_delay(0.25)
		if n.a.species == "eel":
			stun = 0.9
			game.made_sound.emit("zap")
		p.poison += d[2] * (0.0 if game.web.has_trait(p.role, "toxin_resistant") else 1.0)
		warn(n.pos)
		_hurt(d[1], n.a.species)
		return

## Swimming against fast water costs strength, and whoever has none left goes under.
func _current(dt: float) -> void:
	var p := game.player
	if not p.swimming or p.r.moves != "walk" and p.r.moves != "hop": return
	var v := game.world.river.at(p.pos).length()
	if v < 0.45: return
	p.stamina.value = maxf(0.0, p.stamina.value - dt * (v - 0.35) * (0.30 if p.r.moves == "walk" else 0.20))      # rest gives back 0.085 a second
	if p.stamina.value > 0.02: return
	warn(p.pos)
	_hurt(dt * 0.05, "the river")

func _branches(dt: float) -> void:
	var w: Dictionary = game.forest.weather
	var gale: float = smoothstep(0.95, 1.7, w.wind.length()) + 0.8 * float(w.storm) + 0.25 * smoothstep(0.7, 1.0, float(w.rain))
	if gale > 0.05 and game.alive: _next -= dt * gale
	if _next <= 0.0:
		_next = game.rng.randf_range(18.0, 55.0)
		var p := game.player
		var open: float = game.world.land.clearing(game.world.gx(p.pos.x), game.world.gz(p.pos.z))
		if game.world.ground(p.pos) > 0.05 and open < 0.5: drop(p.pos + Vector3(game.rng.randfn(0, 1.6), 0, game.rng.randfn(0, 1.6)) + p.vel * 0.6)
	for b: Dictionary in branches.duplicate():
		b.time += dt
		var fall: float = b.time - 1.1                  # first it cracks, and you have a moment to run
		if fall > 0.0 and not b.down:
			b.node.visible = true
			b.node.position.y = maxf(b.at.y + 0.08, b.at.y + 14.0 - 4.9 * fall * fall)
			b.node.rotation.z = 0.5 * maxf(0.0, 1.0 - fall / 1.7)
			if b.node.position.y <= b.at.y + 0.09:
				b.down = true
				b.node.rotation.z = 0.0
				game.made_sound.emit("crash")
				for n: Wildlife.Actor in game.wildlife.actors: if n.pos.distance_to(b.at) < 14.0: n.brain.alarm = maxf(n.brain.alarm, 0.8)
				if _alive() and Vector2(game.player.pos.x - b.at.x, game.player.pos.z - b.at.z).length() < 0.55 + game.player.body.length * 0.3:
					warn(b.at)
					_hurt(0.38, "a falling branch")
		if b.down and b.time > 40.0: b.node.position.y -= dt * 0.05
		if b.time > 48.0:
			b.node.queue_free()
			branches.erase(b)

func drop(at: Vector3) -> void:
	at.y = game.world.ground(at)
	var n := MeshInstance3D.new()
	if _wood == null: _grow()
	n.mesh = _wood
	n.position = at + Vector3(0, 14, 0)
	n.rotation.y = game.rng.randf() * TAU
	n.visible = false
	add_child(n)
	branches.append({"node": n, "at": at, "time": 0.0, "down": false})
	game.made_sound.emit("crack")
	_tick = 0.0        # include the branch in this frame’s priority check

static func _grow() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Decay._stick(st, Vector3(-1.1, 0, 0), Vector3(0.1, 0.04, 0.1), 0.075, 0.055)
	Decay._stick(st, Vector3(0.1, 0.04, 0.1), Vector3(1.2, 0.0, -0.1), 0.055, 0.02)
	for t: Array in [[-0.4, 0.5, 0.6], [0.0, -0.6, 0.5], [0.4, 0.5, 0.45], [0.7, -0.4, 0.35]]:
		Decay._stick(st, Vector3(t[0], 0.03, 0.05), Vector3(t[0] + 0.45, 0.10, t[1]), 0.028, 0.008)
	st.set_material(Decay._paint(Color(0.17, 0.12, 0.08), 0.95))
	_wood = st.commit()
