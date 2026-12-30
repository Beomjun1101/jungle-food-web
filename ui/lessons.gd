class_name Lessons
extends RefCounted
## The first minutes of an animal. Each lesson is one short sentence, and ends when you have done
## it. They step aside in danger, can be skipped, and never come twice.

const EAT := {
	"rat": ["Press E by fallen fruit or fungi", "Eat leaves or beetles too. Press Q to escape a hunter."],
	"paca": ["Press E for fruit, leaves or grass", "Stay near a river. Press Q to dash into the water."],
	"armadillo": ["Press E to forage or Q to dig for insects", "Look for ants, termites, beetles and worms."],
	"tegu": ["Press E for small prey or hold E over a kill", "Try fruit, beetles and snails. Click to hunt lizards."],
	"tayra": ["Press E by fruit or hold E over a kill", "Follow fruit scents with Q. Click to hunt rats and rabbits."],
	"margay": ["Hold E over prey you have killed", "Creep up on a rat or lizard and press Q to pounce."],
	"catfish": ["Click to catch small fish or press E for crabs", "Use Q to feel for food with your whiskers."],
	"eel": ["Click at small fish or press E for prawns", "Swim close before you release an electric shock."],
	"boa": ["Hold E over prey you have killed", "Wait for a rat or rabbit. Press Q when it comes close."],
	"arapaima": ["Aim at a school of fish and press Q", "A small fish goes down whole. Hold E over a larger kill."],
	"dolphin": ["Click at small fish or press E for prawns", "Press Q to locate prey by its echo. Hold E over a kill."],
	"anaconda": ["Hold E over prey you have killed", "Wait by the bank for a paca or capybara. Press Q up close."],
	"frog": ["Click at an insect close to you", "Creep closer. Click when the cross turns gold."],
	"piranha": ["Hold E over a dead animal to eat, or press E for small food", "Small fish, seeds and the dead feed you."],
	"tapeti": ["Press E beside green plants", "You eat leaves, grass and fallen fruit. Keep listening."],
	"agouti": ["Press E to forage near fallen fruit", "Use Q to find fruit and seeds. You can also eat leaves and fungi."],
	"otter": ["Press E for small prey or hold E over a kill", "Swim towards a fish and press Q to catch it."],
	"puma": ["Hold E over prey you have killed", "Press C to creep closer before you pounce."],
	"blackcaiman": ["Hold E over a carcass to eat", "Press E for small fish and snails in the shallows."],
	"ocelot": ["Kill a small animal, then hold E over its body", "Rats, lizards and frogs are small enough for you."],
	"caiman": ["Kill what comes near, then hold E over its body", "A short press of E finds crabs and small fish."],
	"jaguar": ["Follow a trail, kill, then hold E over the body", "What you leave feeds vultures, beetles and the trees."]}

var game: Game
var steps: Array = []            ## {id, key, text, more}
var over := true
var quiet := false               ## stands aside: something matters more
var opened_web := false
var opened_status := false
var part := 0.0                  ## how much of this one is done
var _at := 0
var _since := 0.0
var _done := -1.0                ## seconds since it was done; the tick stays a moment
var _sum := 0.0
var _yaw := 0.0
var _pitch := 0.0
var _where := Vector3.ZERO
var _meals := 0
var _water := 0.0

## known: the animals whose lessons you have had.
func begin(g: Game, known: Array) -> void:
	game = g
	var who := g.player.role
	var d: Dictionary = Roles.ALL[who]
	steps = []
	_at = 0
	over = who in known
	if over: return
	var first := known.is_empty()
	var fish: bool = d.moves == "fish"
	if first:
		_add("look", "Mouse", "Move the mouse to look around", "")
		var move := "Walk or swim with W A S D" if d.moves == "both" else "Walk with W A S D"
		_add("move", "W A S D", "Swim: W goes where you look" if fish else move, "")
		var run := {"both": "run or swim faster", "hop": "hop fast", "fish": "swim fast"}
		_add("run", "Shift", "Hold Shift to %s" % run.get(d.moves, "run"), "It costs strength. Strength comes back when you go slowly.")
		if not fish: _add("crouch", "C", "Press C to go low and quiet", "Press C again to stand up. A hunter can spot you at close range.")
	elif fish: _add("move", "W", "Swim: W goes where you look", "")
	if g.player.takes_air():
		_add("tell", "", "Swim up for air", "Look up and swim to the surface. When your air runs out, you rise automatically.")
	if who != "frog": _add("strike", "Click", "Click to attack: %s" % d.strike[0].to_lower(), d.strike[1])
	_add("jump", "Space", "Press Space: %s" % d.leap[0].to_lower(), d.leap[1])
	_add("special", "Q", "Q is your skill: %s" % d.skill[0].to_lower(), d.skill[1])
	_add("tell", "", d.sense[0], d.sense[1])
	var meal_key: String = {"frog": "Click", "arapaima": "Q"}.get(who, "E")
	_add("eat", meal_key, EAT[who][0], EAT[who][1])
	if d.moves == "walk": _add("drink", "E", "Go to the edge of the water and press E", "Rivers lie in the low ground. The sign E appears when you are close enough.")
	elif who == "frog": _add("tell", "", "Keep your skin wet", "Sun dries you out. Shade, rain and water make you moist again.")
	var hunters := g.web.eaten_by(who).map(func(l: Dictionary) -> String: return WebView.MANY.get(l.eater, g.web.species[l.eater].name).to_lower())
	_add("tell", "", "Who hunts you", "Watch for %s." % ", ".join(hunters.slice(0, 4)) if not hunters.is_empty() else "Nothing hunts you now. Hunger and wounds can still kill you.")
	if first:
		_add("web", "Tab", "Press Tab to see the food web", "Green lines go to your food, red lines to your hunters.")
		_add("tell", "J", "Eat different foods to grow up", "Each life brings one random quest. Complete it after growing up to rise to the next rank.")
		_add("die", "", "You have one life", "If you die, that life is over, and you are born again at the bottom of the web. J shows your rank.")

func _add(id: String, key: String, text: String, more: String) -> void:
	if id == "web" or id == "die" or id == "look" or id == "move" or not steps.any(func(s: Dictionary) -> bool: return s.id == id and s.text == text):
		steps.append({"id": id, "key": key, "text": text, "more": more})
	_start()

func current() -> Dictionary: return {} if over or _at >= steps.size() else steps[_at]
func ticked() -> bool: return _done >= 0.0

func to(id: String) -> void:
	over = false
	for i in steps.size(): if steps[i].id == id: _at = i
	_start()

func skip() -> void: over = true

func _start() -> void:
	part = 0.0
	_since = 0.0
	_done = -1.0
	_sum = 0.0
	opened_web = false
	if game == null: return
	_yaw = game.player.yaw
	_pitch = game.player.pitch
	_where = game.player.pos
	_meals = game.meals.size()
	_water = game.player.water

func step(dt: float) -> void:
	var s := current()
	if s.is_empty(): return
	var p := game.player
	quiet = not game.alive or p.animal().health < 0.35 or Hud.effects(game).any(func(e: Dictionary) -> bool: return e.id == "danger")
	if quiet: return
	if _done >= 0.0:
		_done += dt
		if _done > 0.9:
			_at += 1
			if _at >= steps.size(): over = true
			else: _start()
		return
	_since += dt
	match s.id:
		"look":
			_sum += absf(angle_difference(_yaw, p.yaw)) + absf(p.pitch - _pitch)
			part = _sum / 1.6
		"move":
			var gone := p.pos.distance_to(_where)
			if gone < 5.0: _sum += gone
			part = _sum / maxf(0.35, p.body.length * 3.0)
		"run":
			if p.input.get("sprint", false) and p.vel.length() > float(p.r.swim if p.swimming else p.r.walk) * 0.8: _sum += dt
			part = _sum / 1.0
		"crouch":
			if p.crouched > 0.6: _sum += dt
			part = _sum / 1.0
		"strike": if p.cool > 0.0 or p._leap >= 0.0: part = 1.0
		"jump": if p._leap >= 0.0 and p._kind == "jump": part = 1.0
		"special": if p.rest_special > 0.0 or p._roll > 0.0 or _since > 25.0: part = 1.0
		"eat": if game.meals.size() > _meals: part = 1.0
		"drink": if p.water > _water + 0.05 or p.water > 0.97: part = 1.0
		"web": if opened_web: part = 1.0
		_: part = _since / 9.0
	_yaw = p.yaw
	_pitch = p.pitch
	_where = p.pos
	part = clampf(part, 0.0, 1.0)
	if part >= 1.0: _done = 0.0
