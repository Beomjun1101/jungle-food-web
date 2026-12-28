extends RefCounted
var web: FoodWeb
func eco(sd := 1) -> Ecosystem: return Ecosystem.new(web, sd)
func first(e: Ecosystem, sp: String) -> Dictionary:
	for a in e.animals.values(): if a.species == sp: return a
	return {}

func run(t) -> void:
	web = FoodWeb.load_file("res://data/food_web.json")
	var e := eco()
	t.check(e.population("rat") == 40, "starting numbers come from the data")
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
	# poison
	oc.health = 1.0
	e.eat_animal(oc.id, first(e, "frog").id)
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
	_experiments(t)

## Change one thing in the web and watch the rest respond (average of several worlds).
func _mean_after(days: int, sp: String, change: Callable) -> float:
	var sum := 0.0
	for sd in 6:
		var e := eco(100 + sd)
		for d in days:
			change.call(e)
			e.step_hours(24)
			if d >= days / 2: sum += e.population(sp)
	return sum / (6.0 * (days - days / 2))

func _drop(e: Ecosystem, sp: String) -> void:
	for a in e.animals.values().duplicate(): if a.species == sp: e.animals.erase(a.id)
	e.recount()

func _experiments(t) -> void:
	var nothing := func(_e): pass
	var frogs := _mean_after(16, "frog", nothing)
	var starved := _mean_after(16, "frog", func(e): for p in ["ants", "mites", "termites", "beetles"]: e.pools[p] = 0.0)
	t.check(starved < frogs * 0.5, "without insects the frogs collapse (%.1f -> %.1f)" % [frogs, starved])
	var rats := _mean_after(20, "rat", nothing)
	var free := _mean_after(20, "rat", func(e): for h in ["ocelot", "boa"]: _drop(e, h))
	t.check(free > rats * 1.1, "without their hunters the rats increase (%.1f -> %.1f)" % [rats, free])
	var cap := _mean_after(24, "capybara", nothing)
	var capfree := _mean_after(24, "capybara", func(e): _drop(e, "jaguar"); _drop(e, "caiman"))
	t.check(capfree > cap * 1.1, "without jaguars and caimans the capybaras increase (%.1f -> %.1f)" % [cap, capfree])
	var e := eco(9)
	while e.population("ocelot") < 14: e.add_animal("ocelot")
	e.step_hours(24 * 25)
	t.check(e.population("ocelot") <= 10, "too many ocelots fall back (%d)" % e.population("ocelot"))
