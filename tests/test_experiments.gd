extends RefCounted
var web: FoodWeb
func eco(sd := 1) -> Ecosystem: return Ecosystem.new(web, sd)

## Change one thing in the web and watch the rest respond (average of several worlds).
## Counts all the named groups together, from the same worlds.
func _mean_after(days: int, groups: Array, change: Callable, worlds := 3) -> float:
	var sum := 0.0
	for sd in worlds:
		var e := eco(100 + sd)
		for d in days:
			change.call(e)
			e.step_hours(24)
			if d >= days / 2: for sp: String in groups: sum += e.population(sp)
	return sum / (float(worlds) * (days - days / 2))

func _drop(e: Ecosystem, sp: String) -> void:
	for a in e.animals.values().duplicate(): if a.species == sp: e.animals.erase(a.id)
	e.recount()

func run(t) -> void:
	web = FoodWeb.load_file("res://data/food_web.json")
	var nothing := func(_e): pass
	var frogs := _mean_after(16, ["frog"], nothing)
	var starved := _mean_after(16, ["frog"], func(e): for p in ["ants", "mites", "termites", "beetles", "flies"]: e.pools[p] = 0.0)
	t.check(starved < frogs * 0.5, "without insects the frogs collapse (%.1f -> %.1f)" % [frogs, starved])
	var rats := _mean_after(20, ["rat"], nothing)
	var free := _mean_after(20, ["rat"], func(e): for h in ["ocelot", "boa", "viper", "owl", "margay", "tayra", "tegu", "caiman", "puma"]: _drop(e, h))
	t.check(free > rats * 1.1, "without their hunters the rats increase (%.1f -> %.1f)" % [rats, free])
	# one species is noisy, so count all the large prey together
	var prey := ["capybara", "peccary", "deer", "paca", "agouti", "armadillo"]
	# (they breed slowly too: it takes a month and several worlds to rise above the noise)
	var with := _mean_after(30, prey, nothing, 6)
	var without := _mean_after(30, prey, func(x): for h in ["jaguar", "puma", "anaconda", "blackcaiman"]: _drop(x, h), 6)
	t.check(without > with * 1.08, "without the great hunters, large prey increase (%.1f -> %.1f)" % [with, without])
	var e := eco(9)
	while e.population("ocelot") < 14: e.add_animal("ocelot")
	e.step_hours(24 * 25)
	t.check(e.population("ocelot") <= 10, "too many ocelots fall back (%d)" % e.population("ocelot"))
