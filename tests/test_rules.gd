extends RefCounted
func run(t) -> void:
	# senses: (distance, light, motion, cover, line of sight)
	var walk := Detection.sight(6, 1.0, 1.0, 0.0, true)
	t.check(Detection.sight(6, 1.0, 0.3, 0.0, true) < walk * 0.5, "stalking is much harder to see than walking")
	t.check(Detection.sight(6, 1.0, 1.0, 0.0, false) == 0.0, "nothing is seen through a tree")
	t.check(Detection.sight(6, 0.1, 1.0, 0.0, true) < walk * 0.5, "darkness hides you")
	t.check(Detection.sight(6, 1.0, 1.0, 0.8, true) < walk * 0.5, "plants hide you")
	t.check(Detection.sight(2, 1.0, 1.0, 0.0, true) > walk, "closer is clearer")
	t.check(Detection.sound(9.0, 8.0) == 0.0 and Detection.sound(3.0, 8.0) > 0.0, "sound has a reach")
	t.check(Detection.scent(8.0, 1.0) > 0.0 and Detection.scent(8.0, -0.5) == 0.0, "scent only travels downwind")
	for v in [Detection.sight(0.0, 1.0, 9.0, 0.0, true), Detection.sound(0.0, 50.0), Detection.scent(0.0, 1.0)]:
		t.check(v >= 0.0 and v <= 1.0, "signals stay between 0 and 1")
	# stamina
	var s := Stamina.new()
	var hidden := Stamina.new()
	t.check(s.capacity == 1.5 and s.value == 1.0, "base stamina now holds 150 points")
	for i in 60:
		s.step(0.1, true)
		hidden.step(0.1, false, true)
	t.check(is_equal_approx(s.value, 1.0 - 6.0 * Stamina.SPRINT_COST / 1.5), "sprinting for six seconds spends 69 of 150 points")
	t.check(is_equal_approx(s.value, hidden.value), "hiding and running cost the same, even at a standstill")
	for i in 70: s.step(0.1, true)
	t.check(s.value > 0.0 and s.value < 0.01, "a full reserve lasts just over thirteen seconds")
	s.step(0.1, false, true)
	t.check(s.value == 0.0 and s.exhausted, "hiding can drain the last of the reserve")
	t.check(not s.spend(0.3), "a tired cat cannot pounce")
	s.step(5.0, false)
	t.check(s.exhausted, "less than 30 percent cannot restart a sprint")
	s.step(5.0, false)
	t.check(s.value > 0.5 and not s.exhausted, "rest brings it back")
	t.check(s.spend(0.3) and is_equal_approx(s.value, 0.55 / s.capacity), "an action costs 30 points from the recovered reserve")
	# brains
	var calm := {"run": 11.0, "walk": 0.6, "boldness": 0.5, "quick": 1.0, "hunter": false}
	var b := AnimalBrain.new(1, calm)
	var out: Dictionary = b.step(0.1, 0.0, Vector2.ZERO)
	t.check(b.state == AnimalBrain.CALM and out.speed <= 0.7, "undisturbed animals feed and wander")
	for i in 8: out = b.step(0.1, 0.45, Vector2.RIGHT)
	t.check(b.state == AnimalBrain.ALERT and out.speed == 0.0, "a weak sign makes it freeze")
	var away := 0.0; var dirs := {}
	for i in 60:
		out = b.step(0.1, 1.0, Vector2.RIGHT)
		away -= out.dir.x * out.speed
		dirs[snappedf(out.dir.angle(), 0.2)] = true
	t.check(b.state == AnimalBrain.FLEE and away > 0.0, "a clear threat makes it run away")
	t.check(dirs.size() >= 3, "it zigzags")
	for i in 900: out = b.step(0.1, 0.0, Vector2.RIGHT)
	t.check(b.state == AnimalBrain.CALM, "and calms down later")
	out = b.step(2.0, 1.0, Vector2.UP)
	t.check(is_finite(out.speed) and out.speed <= 12.0 and out.dir.is_finite(), "a very long frame is safe")
	# individuals
	var bold := AnimalBrain.new(2, calm.merged({"boldness": 0.95}, true))
	var shy := AnimalBrain.new(2, calm.merged({"boldness": 0.05}, true))
	var tb := 99; var ts := 99
	for i in 100:
		bold.step(0.1, 0.6, Vector2.RIGHT); shy.step(0.1, 0.6, Vector2.RIGHT)
		if bold.state == AnimalBrain.FLEE: tb = mini(tb, i)
		if shy.state == AnimalBrain.FLEE: ts = mini(ts, i)
	t.check(ts < tb, "a shy animal runs sooner than a bold one")
	var p1 := []; var p2 := []
	var x := AnimalBrain.new(3, calm); var y := AnimalBrain.new(4, calm)
	for i in 200: p1.append(x.step(0.1, 0.0, Vector2.ZERO).dir); p2.append(y.step(0.1, 0.0, Vector2.ZERO).dir)
	t.check(p1 != p2, "two animals never wander the same way")
	# hunters
	var h := AnimalBrain.new(5, {"run": 13.0, "walk": 0.9, "boldness": 0.7, "quick": 1.0, "hunter": true})
	h.hunger = 0.9
	for i in 20: out = h.step(0.1, 0.5, Vector2.RIGHT, 20.0)
	t.check(h.state == AnimalBrain.STALK and out.dir.x > 0.5 and out.speed < 2.0, "a hungry hunter creeps toward prey")
	for i in 5: out = h.step(0.1, 0.8, Vector2.RIGHT, 5.0)
	t.check(h.state == AnimalBrain.CHARGE and out.speed > 8.0, "and charges when close")
	for i in 150: out = h.step(0.1, 0.8, Vector2.RIGHT, 9.0)
	t.check(h.state != AnimalBrain.CHARGE, "but it cannot run for long")
	var full := AnimalBrain.new(5, {"run": 13.0, "walk": 0.9, "boldness": 0.7, "quick": 1.0, "hunter": true})
	full.hunger = 0.05
	for i in 20: full.step(0.1, 0.8, Vector2.RIGHT, 20.0)
	t.check(full.state in [AnimalBrain.CALM, AnimalBrain.ALERT], "a full hunter does not hunt")
	# day
	var d := DayCycle.new(12.0)
	t.check(d.darkness() == 0.0 and d.sun_elevation() > 0.9, "noon is bright")
	var dark := 0.0
	var down := 0.0
	for i in int(DayCycle.DAY_SECONDS):
		d.step(1.0)
		if d.darkness() > 0.6: dark += 1.0
		if d.sun_elevation() <= 0.0: down += 1.0
	t.check(absf(d.hour - 12.0) < 0.01, "day and night together last 20 minutes")
	t.check(absf(down - 600.0) <= 5.0 and dark > 420.0, "the sun is up for 10 and down for 10 (%.0f s, truly dark for %.0f)" % [down, dark])
