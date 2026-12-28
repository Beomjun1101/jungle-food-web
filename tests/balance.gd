extends SceneTree
## Long balance check. godot --headless --path . -s tests/balance.gd -- <first_seed> <count> [verbose]
func _init() -> void:
	var arg := OS.get_cmdline_user_args()
	var web := FoodWeb.load_file("res://data/food_web.json")
	var bad := 0
	for sd in range(int(arg[0]), int(arg[0]) + int(arg[1])):
		var e := Ecosystem.new(web, sd)
		var lo := {}; var hi := {}; var gone := {}; var mean := {}
		for d in 30:
			e.step_hours(24)
			for sp in web.species:
				if web.species[sp].kind == "animal":
					var n := e.population(sp)
					lo[sp] = mini(lo.get(sp, 999), n); hi[sp] = maxi(hi.get(sp, 0), n); mean[sp] = mean.get(sp, 0.0) + n / 30.0
					gone[sp] = gone.get(sp, 0) + (1 if n == 0 else 0)
		var line := ""
		for sp in lo:
			var s: Dictionary = web.species[sp]
			var wrong: bool = gone[sp] > (4 if s.start <= 3 else 0) or hi[sp] > s.max
			if wrong: bad += 1
			if wrong or arg.size() > 2: line += "%s%s %d-%d(%.0f)  " % ["!!" if wrong else "", sp, lo[sp], hi[sp], mean[sp]]
		if arg.size() > 2 or "!!" in line:
			print(sd, ": ", line, "| births ", e.births, " arrivals ", e.arrivals, " | ", e.deaths)
			if arg.size() > 2: print("    ", " ".join(e.summary().split(" ").slice(55)))
	print("seeds %s+%s: %d problems" % [arg[0], arg[1], bad])
	quit(1 if bad > 0 else 0)
