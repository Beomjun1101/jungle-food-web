extends RefCounted
const LIMIT := 1.6         ## about half as much again as it takes now (1.0 to 1.2)

func run(t) -> void:
	var land := Land.new(7)
	# endless and seamless
	for p in [Vector2(0, 0), Vector2(1500, -900), Vector2(-60000, 42000), Vector2(100000, 100000)]:
		t.check(is_finite(land.height(p.x, p.y)), "land exists at %s" % p)
	var worst := 0.0
	for i in 4000: worst = maxf(worst, absf(land.height(i * 0.5, 300.0) - land.height(i * 0.5 + 0.5, 300.0)))
	t.check(worst < 0.6, "ground has no cliffs or seams (%.2f)" % worst)
	var wet := 0; var n := 0; var open := 0
	for i in 60: for j in 60:
		n += 1
		var x := i * 50.0; var z := j * 50.0
		if land.height(x, z) < 0.0: wet += 1
		if land.clearing(x, z) > 0.5: open += 1
	t.check(wet > n * 0.04 and wet < n * 0.35, "rivers cover a natural share (%d of %d)" % [wet, n])
	t.check(open > n * 0.02 and open < n * 0.3, "clearings exist (%d)" % open)
	# nothing repeats
	var same := 0
	for k in range(1, 40):
		var d := 0.0
		for i in 30: d += absf(land.height(i * 9.0, 5.0) - land.height(i * 9.0 + k * 256.0, 5.0))
		if d < 1.0: same += 1
	t.check(same == 0, "no piece of land repeats")
	t.check(absf(Land.new(8).height(10, 10) - land.height(10, 10)) > 0.0001, "another seed is another land")

	var web := FoodWeb.load_file("res://data/food_web.json")
	var f := Forest.new(web, land, 7)
	f.update(Vector2.ZERO, 0.0)
	t.check(f.regions.size() == 9, "only the nine regions around the player are alive")
	var here := f.region_at(Vector2.ZERO); var there := f.region_at(Vector2(Forest.REGION, 0))
	t.check(here != there and here.summary() != there.summary(), "neighbouring regions differ")
	var kinds := {}
	for r in f.regions.values(): for sp in web.species: if r.population(sp) > 0: kinds[sp] = true
	t.check(kinds.size() >= 45, "many animal species live around the player (%d)" % kinds.size())
	# animals keep existing when you leave and come back
	var a: Dictionary = here.animals.values()[0]
	f.update(Vector2(9000, 9000), 1.0)
	f.update(Vector2.ZERO, 1.0)
	t.check(f.region_at(Vector2.ZERO) == here, "a region is remembered after you leave")
	t.check(absf(here.hour - f.hour) < 1.5, "and time has passed there")
	# migration
	var moved := f.migrations
	for i in 6: f.update(Vector2.ZERO, 24.0)
	t.check(f.migrations > moved, "animals walk between regions")
	var ids := {}
	var dup := 0
	for r in f.regions.values(): for id in r.animals:
		if ids.has(id): dup += 1
		ids[id] = true
	t.check(dup == 0, "every animal in the forest has its own identity (%d duplicates)" % dup)
	t.check(here.weather == there.weather, "neighbours share the same sky")
	# habitat
	var dry := Ecosystem.new(web, 1, {"water": 0.0, "flooded": 0.0, "forest": 1.0, "canopy": 1.0, "clearing": 0.3})
	t.check(dry.population("dolphin") == 0 and dry.population("piranha") == 0, "no fish on dry land")
	t.check(dry.population("rat") > 0, "but forest animals live there")
	dry.step_hours(48)
	t.check(is_finite(dry.soil) and dry.biomass("smallfish") == 0.0, "a region without water stays stable")
	var ms := INF  # the quickest hour, so a busy computer does not blur the answer
	var yard := INF  # the same computer doing a fixed piece of work at the same time: its speed can halve from one minute to the next
	for i in 14:
		var t1 := Time.get_ticks_usec()
		_fixed_work()
		yard = minf(yard, (Time.get_ticks_usec() - t1) / 1000.0)
		var t0 := Time.get_ticks_usec()
		f.update(Vector2.ZERO, 1.0)
		ms = minf(ms, (Time.get_ticks_usec() - t0) / 1000.0)
	print("nine regions: %.1f ms per game hour, fixed work %.1f ms, ratio %.2f" % [ms, yard, ms / yard])
	t.check(ms < yard * LIMIT, "background life is cheap (%.1f ms per game hour, %.2f of the fixed work)" % [ms, ms / yard])
	# spreading the work over many frames gives the same number of hours
	var g := Forest.new(web, Land.new(4), 4)
	g.update(Vector2.ZERO, 0.0)
	for i in 60: g.work(Vector2.ZERO, 0.1)
	t.check(g.hour >= 11.0 and g.hour <= 12.0, "work() keeps time (%.1f)" % g.hour)
	for r: Ecosystem in g.regions.values(): t.check(absf(r.hour - g.hour) <= 1.0, "every region keeps up")

func _fixed_work() -> void:
	var d := {}
	for i in 200: d["k%d" % i] = {"a": i * 0.5, "b": 1.0}
	var keys := d.keys()
	var sum := 0.0
	for i in 200000:
		var x: Dictionary = d[keys[i % 200]]
		sum += x.a * x.b
	d.sum = sum
