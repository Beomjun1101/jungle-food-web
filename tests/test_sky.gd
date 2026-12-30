extends RefCounted
## The day, the weather, and who is awake when.

func run(t) -> void:
	_day(t)
	_light(t)
	_weather(t)
	_kept(t)
	_awake(t)
	_heard(t)
	_showers(t)
	_near(t)

func _day(t) -> void:
	var c := DayCycle.new(6.0)
	var names := []
	var steps := int(DayCycle.DAY_SECONDS)
	for i in steps:
		c.step(1.0)
		if names.is_empty() or names[-1] != c.period(): names.append(c.period())
	t.check(absf(angle_difference(c.hour / 24.0 * TAU, TAU / 4.0)) < 0.001, "one day passes in DAY_SECONDS")
	t.check(names == ["sunrise", "morning", "midday", "afternoon", "sunset", "twilight", "night", "before dawn", "sunrise"] or names == ["sunrise", "morning", "midday", "afternoon", "sunset", "twilight", "night", "before dawn"], "the eight parts of the day follow each other %s" % [names])
	var was := DayCycle.new(6.5).to_sun()
	var worst := 0.0
	for i in 100:
		var now := DayCycle.new(6.5 + i * 0.1).to_sun()
		worst = maxf(worst, was.angle_to(now))
		was = now
	t.check(worst > 0.0 and worst < 0.06, "the sun moves smoothly (%.3f)" % worst)
	t.check(DayCycle.new(7.0).to_sun().x * DayCycle.new(17.0).to_sun().x < 0.0, "morning and evening shadows point opposite ways")
	var many := DayCycle.new(3.0)
	for i in 5 * 24 * 10: many.step(DayCycle.DAY_SECONDS / 240.0)
	t.check(absf(many.hour - 3.0) < 0.01, "after five days it is the same hour (%.3f)" % many.hour)

func _light(t) -> void:
	var worst := 0.0
	var was := Atmosphere.look(0.0)
	for i in range(1, 481):
		var now := Atmosphere.look(i * 0.05)
		for k: String in ["top", "low", "amb"]:
			var a: Color = was[k]
			var b: Color = now[k]
			worst = maxf(worst, maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b))))
		worst = maxf(worst, absf(was.fill - now.fill))
		was = now
	t.check(worst < 0.09, "light never jumps (%.3f in 3 minutes)" % worst)
	var noon := Atmosphere.look(12.0)
	var dusk := Atmosphere.look(18.0)
	var late := Atmosphere.look(23.0)
	t.check(dusk.low.r > dusk.low.b * 2.0 and noon.low.g > noon.low.r, "sunset is orange and noon is clear")
	t.check(late.amb.b > late.amb.r and late.fill < noon.fill * 0.5, "night is blue and dim")

func _weather(t) -> void:
	# the odds the game promises, over a whole year and in each season
	var mean := {}
	for i in 240:
		var o := Weather.odds(i * Weather.YEAR / 240.0)
		var sum := 0.0
		for k: String in o:
			mean[k] = mean.get(k, 0.0) + o[k] / 240.0
			sum += o[k]
			if o[k] < 0.0: t.check(false, "%s has no odds below nothing" % k)
		if absf(sum - 1.0) > 1e-6: t.check(false, "the odds of a day add up to one")
	for x: Array in [["clear", 0.60], ["light rain", 0.20], ["heavy rain", 0.025], ["windy", 0.10]]: t.check(absf(mean[x[0]] - x[1]) < 0.001, "%s: %.1f%% of the year" % [x[0], mean[x[0]] * 100.0])
	t.check(absf(mean["overcast"] + mean["mist"] + mean["storm"] - 0.075) < 0.001, "everything else: 7.5%")
	var wet_day := Weather.odds(Weather.YEAR * 0.25)
	var dry_day := Weather.odds(Weather.YEAR * 0.75)
	t.check(wet_day["light rain"] > 2.0 * dry_day["light rain"] and dry_day.windy > wet_day.windy and dry_day.clear > wet_day.clear, "the wet season brings rain, the dry one wind and sun")
	t.check(Weather.season(Weather.YEAR * 0.25) == "Wet season" and Weather.season(Weather.YEAR * 0.75) == "Dry season", "the seasons have their names")
	# and what really happens, minute by minute
	var share := {}
	var starts := {}
	var lengths := []
	var jump := 0.0
	var total := 0.0
	var since := 0.0
	for luck in 12:
		var w := Weather.new(luck)
		var kind := w.kind
		var old: float = w.now.rain
		var h := 0.0
		while h < Weather.YEAR * 24.0 * 2.0:
			w.step(0.1, fposmod(6.0 + h, 24.0))
			h += 0.1
			total += 0.1
			since += 0.1
			share[w.kind] = share.get(w.kind, 0.0) + 0.1
			if w.kind != kind:
				kind = w.kind
				lengths.append(since)
				since = 0.0
				starts[int(fposmod(6.0 + h, 24.0))] = true
			jump = maxf(jump, absf(w.now.rain - old))
			old = w.now.rain
			for k: String in ["rain", "cloud", "wet", "storm", "mist", "warmth"]:
				if w.now[k] < 0.0 or w.now[k] > 1.0: t.check(false, "%s leaves 0..1" % k)
	for x: Array in [["clear", 0.60, 0.04], ["light rain", 0.20, 0.035], ["heavy rain", 0.025, 0.015], ["windy", 0.10, 0.025]]: t.check(absf(share[x[0]] / total - x[1]) < x[2], "%s in %.1f%% of all hours, wanted %.1f%%" % [x[0], share[x[0]] / total * 100.0, x[1] * 100.0])
	t.check(share.size() == Weather.KINDS.size(), "every kind of weather comes")
	t.check(jump < 0.2, "rain comes and goes slowly (%.2f)" % jump)
	t.check(starts.size() == 24 and lengths.max() > 4.0 * lengths.min(), "at any hour, and for as long as it likes")
	# mist: none in clear weather, some after rain, and then it goes
	var m := Weather.new(3)
	m.settle("clear")
	m._steam = 0.0
	for i in 30: m.force("clear"); m.step(0.1, 6.0)
	t.check(m.now.mist < 0.01, "clear weather has no mist, not even at dawn")
	m.settle("light rain")
	for i in 10: m.force("light rain"); m.step(0.1, 12.0)
	for i in 14: m.force("clear"); m.step(0.1, 12.0)
	var risen: float = m.now.mist
	for i in 60: m.force("clear"); m.step(0.1, 12.0)
	t.check(risen > 0.08 and m.now.mist < 0.01, "when rain stops a light mist rises (%.2f), and later it is gone" % risen)
	var a := Weather.new(9)
	var b := Weather.new(9)
	for i in 300:
		a.step(0.1, 12.0)
		b.step(0.1, 12.0)
	t.check(a.now == b.now, "the same seed gives the same weather")
	var r := Weather.new(2)
	r.force("heavy rain")
	for i in 40: r.step(0.05, 14.0)
	t.check(r.now.rain > 0.7 and r.now.wet > 0.7 and r.now.cloud > 0.8, "heavy rain wets everything")
	r.force("clear")
	for i in 40: r.step(0.05, 14.0)
	t.check(r.now.rain < 0.05 and r.now.wet > 0.4, "after rain the leaves stay wet")

func _kept(t) -> void:
	var w := Weather.new(4)
	w.force("storm")
	for i in 20: w.step(0.05, 15.0)
	var x := Weather.new(99)
	x.load_dict(w.to_dict())
	t.check(x.now == w.now and x.kind == w.kind, "a save keeps the weather")
	for i in 200:
		w.step(0.1, 15.0)
		x.step(0.1, 15.0)
	t.check(x.now == w.now, "and what comes after it")
	x.load_dict({"rain": NAN, "kind": 7, "left": "x", "wind": 3})
	t.check(is_finite(x.now.rain), "damaged weather does no harm")
	x.load_dict({"rain": 0.8, "warmth": 0.2, "mist": 0.4, "wind": Vector2(0.5, 0.1)})
	t.check(is_equal_approx(x.now.warmth, 0.2), "older saves still load")

func _awake(t) -> void:
	for g: String in ["ocelot", "bat", "owl", "treefrog", "macaw", "howler", "iguana", "deer", "jaguar", "tapeti"]:
		var worst := 0.0
		for i in 480: worst = maxf(worst, absf(Activity.level(g, "", i * 0.05, 0.0) - Activity.level(g, "", i * 0.05 + 0.05, 0.0)))
		t.check(worst < 0.08, "%s wakes and falls asleep slowly (%.3f)" % [g, worst])
	t.check(Activity.level("macaw", "day", 7.0, 0.0) > 1.5 * Activity.level("macaw", "day", 13.0, 0.0), "birds are busiest in the morning")
	t.check(Activity.level("iguana", "day", 12.5, 0.0) > Activity.level("iguana", "day", 6.5, 0.0) * 2.0, "lizards wait for the sun")
	t.check(Activity.level("bat", "night", 21.0, 0.0) > 0.8 and Activity.level("bat", "night", 12.0, 0.0) < 0.05, "bats fly at night only")
	t.check(Activity.level("deer", "any", 6.0, 0.0) > Activity.level("deer", "any", 13.0, 0.0) * 2.0, "deer feed at dawn")
	t.check(Activity.level("coati", "night", 23.0, 0.0) > 0.6, "a kinkajou keeps its own hours")
	t.check(Activity.level("macaw", "day", 7.0, 1.0) < 0.6 * Activity.level("macaw", "day", 7.0, 0.0) and Activity.level("treefrog", "night", 21.0, 1.0) >= Activity.level("treefrog", "night", 21.0, 0.0), "rain sends birds to shelter, not frogs")

func _near(t) -> void:
	var share := {}
	for hour: float in [8.0, 23.0]:
		var g := Game.new()
		t.root.add_child(g)
		g.set_process(false)
		g.setup(7, 1, 3)
		g.progress = g.practise("ocelot")
		g.begin()
		g.skip_to(hour)
		g.forest.sky.force("clear")
		g.wildlife.leave_all()
		g.wildlife.invite = []
		var e := g.eco()
		for sp: String in ["macaw", "toucan", "squirrelmonkey", "howler", "capuchin"]:
			for i in 3: e.add_animal(sp)
			for id: int in e._by_species[sp].slice(-3): g.wildlife.add(e, e.animals[id], g.player.pos + Vector3(8 + i_of(sp) * 3, 0, 6))
		var sleeping := 0
		var all := 0
		var day_birds := 0
		var asleep_birds := 0
		for i in 900:
			g.player.animal().health = 1.0
			g.player.animal().energy = 0.8
			g.step(0.1)
			if i % 50 == 49:
				for n: Wildlife.Actor in g.wildlife.actors:
					all += 1
					if n.asleep: sleeping += 1
					if n.a.species in ["macaw", "toucan", "squirrelmonkey", "howler", "capuchin"]:
						day_birds += 1
						if n.asleep: asleep_birds += 1
					if n.asleep and n.vel.length() > 0.3: t.check(false, "a sleeping %s moves" % n.a.species)
		print("   %d h: %d of %d day monkeys and parrots rest" % [int(hour), asleep_birds, day_birds])
		share[hour] = float(asleep_birds) / maxf(1.0, day_birds)
		t.check(all > 100 and sleeping < all * 0.8, "at %d o'clock %d of %d animals rest" % [int(hour), sleeping, all])
		g.free()
	t.check(share[23.0] > share[8.0] + 0.3, "monkeys and parrots sleep at night (%.2f) more than by day (%.2f)" % [share[23.0], share[8.0]])

func i_of(sp: String) -> int: return ["macaw", "toucan", "squirrelmonkey", "howler", "capuchin"].find(sp)

func _heard(t) -> void:
	# dawn is loud with birds, noon belongs to cicadas, night to insects and frogs
	var at := func(hour: float, rain: float, wet: float, water: float, fish: bool) -> Dictionary: return Soundscape.mix(hour, {"rain": rain, "wet": wet, "storm": 0.0}, water, fish)
	var dawn: Dictionary = at.call(6.3, 0.0, 0.4, 0.0, false)
	var noon: Dictionary = at.call(13.0, 0.0, 0.4, 0.0, false)
	var night: Dictionary = at.call(22.0, 0.0, 0.4, 0.0, false)
	t.check(dawn.bed_dawn > 0.4 and noon.bed_dawn < 0.05 and night.bed_dawn == 0.0, "the bird choir sings at dawn only")
	t.check(noon.bed_noon > dawn.bed_noon + 0.2 and night.bed_noon < 0.05, "cicadas belong to the heat")
	t.check(night.bed_night > 0.4 and noon.bed_night < 0.02, "crickets belong to the night")
	t.check(at.call(22.0, 0.0, 0.9, 1.0, false).bed_frogs > 2.0 * at.call(22.0, 0.0, 0.2, 0.0, false).bed_frogs, "frogs are loudest on wet nights at the water")
	var wet: Dictionary = at.call(13.0, 1.0, 1.0, 0.0, false)
	t.check(wet.rain > 0.5 and wet.bed_noon < noon.bed_noon * 0.5 and wet.bed_day < noon.bed_day, "rain covers the other voices")
	t.check(at.call(13.0, 0.0, 0.95, 0.0, false).drip > 0.15 and noon.drip == 0.0, "leaves drip after rain")
	var under: Dictionary = at.call(13.0, 0.0, 0.4, 1.0, true)
	t.check(under.bed_under > 0.3 and under.bed_noon < noon.bed_noon * 0.35, "under water the forest is far away")
	for n: String in under: t.check(ResourceLoader.exists("res://assets/sounds/%s.ogg" % n), "%s has a sound" % n)
	var jump := 0.0
	for n: String in under:
		for i in 480: jump = maxf(jump, absf(float(at.call(i * 0.05, 0.0, 0.4, 0.5, false)[n]) - float(at.call(i * 0.05 + 0.05, 0.0, 0.4, 0.5, false)[n])))
	t.check(jump < 0.05, "no sound starts or stops at once (%.3f)" % jump)

func _showers(t) -> void:
	var g := Game.new()
	t.root.add_child(g)
	g.set_process(false)
	g.headless_setup(7)
	var s := Soundscape.new()
	g.add_child(s)
	s.setup(g)
	var rain: AudioStreamPlayer = s._beds.rain
	t.check(not rain.playing and rain.stream.loop, "rain waits in silence before the shower")
	s._bed("rain", 0.4, 5.0)
	var playback := rain.get_stream_playback()
	var quiet := rain.volume_db
	s._bed("rain", 0.85, 0.1)
	var loud := rain.volume_db
	t.check(rain.get_stream_playback() == playback and loud > quiet, "stronger rain keeps playing the same loop")
	s._bed("rain", 0.0, 0.1)
	t.check(rain.playing and rain.volume_db < loud, "rain fades before stopping")
	s._bed("rain", 0.0, 5.0)
	t.check(not rain.playing, "the silent rain decoder stops")
	s._bed("rain", 0.4, 0.1)
	t.check(rain.playing and not s._beds.bed_under.playing, "a new shower only starts the required layer")

	var drops := Rainfall.new()
	g.add_child(drops)
	drops.setup(g)
	for q in 3:
		g.quality = q
		g.forest.sky.settle("storm")
		drops.step(0.04)
		t.check(drops._drops.multimesh.visible_instance_count == Rainfall.DROPS[q], "the full field falls in a storm")
		g.forest.sky.settle("light rain")
		for i in 30: drops.step(0.04)
		var rings := drops._crowns.multimesh.visible_instance_count
		t.check(drops._drops.multimesh.visible_instance_count == ceili(0.35 * Rainfall.DROPS[q]), "light rain submits only the visible groups")
		t.check(rings > 0 and drops._next < rings and drops._crowns.multimesh.get_instance_transform(rings - 1).origin.y > -1.0, "visible splashes refresh even at reduced quality")
		g.forest.sky.settle("clear")
		drops.step(0.04)
		t.check(not drops._crowns.visible and drops._drops.multimesh.visible_instance_count < Rainfall.DROPS[q] / 10.0, "wet leaves drip without a full shower")
		g.forest.weather.wet = 0.2
		drops.step(0.04)
		t.check(not drops._drops.visible and drops._drops.multimesh.visible_instance_count == 0, "no rain geometry after drying")
	g.free()
