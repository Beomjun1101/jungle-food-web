extends RefCounted
var web: FoodWeb
func eco(sd := 1) -> Ecosystem: return Ecosystem.new(web, sd)
func first(e: Ecosystem, sp: String) -> Dictionary:
	for a in e.animals.values(): if a.species == sp: return a
	return {}

func run(t) -> void:
	web = FoodWeb.load_file("res://data/food_web.json")
	var e := eco()
	t.check(e.population("rat") == int(web.species.rat.start), "starting numbers come from the data")
	# individuals
	var seen := {}
	for a in e.animals.values():
		var k := "%s %.5f %.5f" % [a.species, a.size, a.boldness]
		t.check(not seen.has(k), "no two animals are copies: " + k)
		seen[k] = true
	# starvation
	e = eco()
	var j := first(e, "jaguar")
	j.energy = 0.0
	e.hold(j.id)
	e.step_hours(48)
	t.check(not e.animals.has(j.id), "an animal that never eats dies")
	# death -> carrion -> soil -> plants
	e = eco()
	var c0: float = e.pools["carrion"]
	var cap := first(e, "capybara")
	t.check(e.kill(cap.id, ""), "kill reports success")
	t.check(not e.kill(cap.id, ""), "an animal dies only once")
	t.check(e.pools["carrion"] > c0 + 20.0, "a dead capybara becomes carrion")
	var rich := eco(); var poor := eco()
	for x in [rich, poor]:
		x.animals.clear(); x.recount()
		x.pools["grass"] = 200.0
	rich.soil = 1.4; poor.soil = 0.5
	rich.step_hours(24); poor.step_hours(24)
	t.check(rich.pools["grass"] > poor.pools["grass"] * 1.05, "rich soil grows plants faster")
	var dead := eco(); dead.animals.clear(); dead.recount(); dead.pools["carrion"] = 200.0; dead.soil = 0.8
	var clean := eco(); clean.animals.clear(); clean.recount(); clean.pools["carrion"] = 0.0; clean.soil = 0.8
	dead.step_hours(48); clean.step_hours(48)
	t.check(dead.soil > clean.soil, "carrion feeds the soil")
	# eating
	e = eco()
	var oc := first(e, "ocelot"); oc.energy = 0.3
	var rat := first(e, "rat")
	t.check(e.eat_animal(oc.id, rat.id), "ocelot eats a rat")
	t.check(oc.energy > 0.3 and not e.animals.has(rat.id), "it gains energy and the rat is gone")
	t.check(e.flow("ocelot", "rat") > 0.0, "the meal shows as energy flow")
	t.check(not e.eat_pool(oc.id, "grass"), "ocelot cannot eat grass")
	var tap := first(e, "tapeti"); tap.energy = 0.3
	t.check(e.eat_pool(tap.id, "grass") and tap.energy > 0.3, "tapeti eats grass")
	# Only the hairy-legged vampire drinks from a bird. Neither kind kills its host.
	var bat := first(e, "vampire")
	var bird := first(e, "curassow")
	bat.energy = 0.2
	bat.kind = "desmodus_rotundus"
	t.check(not e.eat_animal(bat.id, bird.id), "the common vampire leaves birds alone")
	bat.kind = "diphylla_ecaudata"
	var carrion: float = e.pools.carrion
	t.check(e.eat_animal(bat.id, bird.id) and bat.energy > 0.2, "the hairy-legged vampire feeds on blood")
	t.check(e.animals.has(bird.id) and bird.health == 1.0 and e.pools.carrion == carrion, "the host survives without a carcass")
	# poison
	oc.health = 1.0
	var bad := first(e, "frog"); bad.kind = "dendrobates_tinctorius"
	e.eat_animal(oc.id, bad.id)
	t.check(oc.health < 0.75, "frog poison harms an ocelot")
	var sn := first(e, "groundsnake")
	e.eat_animal(sn.id, first(e, "frog").id)
	t.check(sn.health == 1.0, "the resistant snake is not harmed")
	# herd
	e = eco()
	t.check(e.attack_risk("jaguar", "peccary") > 0.0, "a herd is dangerous")
	var herd := e.attack_risk("jaguar", "peccary")
	var keep := true
	for a in e.animals.values().duplicate():
		if a.species == "peccary":
			if keep: keep = false
			else: e.animals.erase(a.id)
	e.recount()
	t.check(e.attack_risk("jaguar", "peccary") < herd * 0.5, "a lone peccary is much safer to attack")
	# wounded only
	e = eco()
	var ca := first(e, "caiman"); var pi := first(e, "piranha")
	t.check(not e.can_eat(pi.id, ca.id), "piranhas leave a healthy caiman alone")
	ca.health = 0.3
	t.check(e.can_eat(pi.id, ca.id), "piranhas may eat a badly wounded caiman")
	# held
	e = eco(3)
	var held := []
	for a in e.animals.values(): if a.species == "rat": held.append(a.id); e.hold(a.id)
	var eaten := false
	for i in 24:
		for id in held: if e.animals.has(id): e.animals[id].energy = 1.0; e.animals[id].age = 0.0
		e.step_hours(1)
	for id in held: eaten = eaten or not e.animals.has(id)
	t.check(not eaten, "animals near the player are not eaten in the background")
	# variety and repeatability
	var a1 := eco(5); var a2 := eco(5); var b := eco(6)
	for x in [a1, a2, b]: x.step_hours(72)
	t.check(a1.summary() == a2.summary(), "the same seed gives the same world")
	t.check(a1.summary() != b.summary(), "another seed gives another world")
	t.check(a1.weather_log.size() >= 3 and a1.weather_log[0] != a1.weather_log[1] and a1.weather_log[1] != a1.weather_log[2], "no two days have the same weather")
	# long and odd steps
	a1.step_hours(0.0)
	a1.step_hours(0.25)
	t.check(a1.population("rat") >= 0 and is_finite(a1.soil), "small steps are safe")
	# the player's own animal
	e = eco()
	var me: Dictionary = e.add_animal("ocelot", true)
	me.energy = 0.9
	e.step_hours(12)
	t.check(e.animals.has(me.id) and me.energy < 0.9, "the player's animal lives by the same rules and gets hungry")
