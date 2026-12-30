extends RefCounted
## Closing the game, a crash or a visit to practice must neither heal you nor cost you anything.
const PATH := "user://test_life.sav"

func run(t) -> void:
	var g := _life("frog", 1)
	var h := Game.new()
	h.setup(7, 0, 99)
	for role: String in Roles.ALL: _round_trip(t, role, g, h)
	g.free()
	h.free()
	_files(t)

func _life(role: String, luck: int) -> Game:
	var g := Game.new()
	g.setup(7, 0, luck)
	_as(g, role)
	return g

func _as(g: Game, role: String) -> void:
	var climb := Progress.new(3)
	climb.begin(role)
	climb.growth = 1.0
	climb.open_quests()
	climb.quests[0].count = 0.5
	g.progress = climb
	if g.alive: g._clear()
	g.begin()

func _wound(g: Game) -> void:
	var p := g.player
	for i in 30: g.step(0.05)
	var a := p.animal()
	a.health = 0.31; a.energy = 0.22
	p.body_heat = 0.17
	p.water = 0.44; p.stamina.value = 0.27; p.stamina.exhausted = true
	p.rest_special = 17.0; p.cool = 0.6; p.crouched = 1.0
	p.bleeding = 0.08; p.poison = 0.05
	p._places = [[g.world.global_xz(p.pos), p._clock]]
	p._tasted = {4242: true}
	g.bugs.gone = {Vector3i(3, -2, 1): p._clock - 20.0}
	g.lived = 31.5
	g.meals = ["panthera_onca"]
	g.cycle.hour = 21.3
	g.journal = {"panthera_onca": {"eaten": 2}}

func _round_trip(t, role: String, g: Game, h: Game) -> void:
	_as(g, role)
	_wound(g)
	if role == "agouti":
		g.player.sniff = 11.0
		g.player.rest_full = 18.0
	var d := g.state()
	var expected := g.player.body_heat
	match role:
		"frog": d.player.erase("body_heat"); expected = 0.5      # earlier saves
		"tapeti": d.player.body_heat = NAN; expected = 0.5
		"caiman": d.player.body_heat = 2.0; expected = 1.0
	var was := g.world.global_xz(g.player.pos)
	t.check(h.resume(bytes_to_var(var_to_bytes(d))), "%s: a saved life can go on" % role)
	var p := h.player
	var a := p.animal()
	t.check(p.role == role and h.alive and h.progress.role == role and h.progress.quests.size() == g.progress.quests.size() and is_equal_approx(h.progress.quests[0].count, g.progress.quests[0].count) and h.progress.quests[0].count > 0.0, "%s: same animal, same quests" % role)
	t.check(is_equal_approx(a.health, 0.31) and is_equal_approx(a.energy, 0.22) and a.size == g.player.animal().size, "%s: loading does not heal or feed (%.2f, %.2f)" % [role, a.health, a.energy])
	t.check(is_equal_approx(p.body_heat, expected), "%s: restore body warmth safely" % role)
	t.check(is_equal_approx(p.water, 0.44) and is_equal_approx(p.stamina.value, 0.27) and p.stamina.exhausted, "%s: thirst and tiredness stay" % role)
	t.check(is_equal_approx(p.bleeding, 0.08) and is_equal_approx(p.poison, 0.05), "%s: wounds go on bleeding, poison goes on burning" % role)
	if role == "agouti": t.check(p.sniff == 11.0 and p.rest_full == 18.0, "the fruit scent and its cooldown resume together")
	t.check(is_equal_approx(p.rest_special, 17.0), "%s: a skill is not ready sooner" % role)
	t.check(h.world.global_xz(p.pos).distance_to(was) < 0.6, "%s: same place (%.2f m away)" % [role, h.world.global_xz(p.pos).distance_to(was)])
	if p.is_fish(): t.check(h.world.ground(p.pos) < -0.2 and p.pos.y < 0.0, "a fish wakes up in water")
	else: t.check(p.pos.y >= maxf(h.world.ground(p.pos), -10.0) - 0.01, "%s wakes up on the ground" % role)
	t.check(is_equal_approx(h.cycle.hour, 21.3) and is_equal_approx(h.lived, 31.5) and h.meals == ["panthera_onca"], "%s: same hour, same days lived" % role)
	t.check(p._places.size() == 1 and p._clock - p._places[0][1] < 1.0, "%s: places you emptied stay empty" % role)
	t.check(p._tasted == {4242: true}, "%s: an animal you bit is not counted again" % role)
	t.check(h.bugs.gone.has(Vector3i(3, -2, 1)) and absf(p._clock - h.bugs.gone[Vector3i(3, -2, 1)] - 20.0) < 1.0, "%s: eaten insects stay eaten" % role)
	h.step(0.05)
	t.check(h.alive and h.player.animal().health < 0.311, "%s: life goes on" % role)

## A browser writes its files some seconds late. A copy that is safe at once closes that gap.
class _Shelf:
	var held := {}
	func put(k: String, v: String) -> bool: held[k] = v; return true
	func take(k: String) -> String: return held.get(k, "")
	func drop(k: String) -> void: held.erase(k)

func _late(t) -> void:
	SaveFile.remove(PATH)
	var shelf := _Shelf.new()
	SaveFile.twin = shelf
	SaveFile.write(PATH, {"a": 1})
	var before := FileAccess.get_file_as_bytes(PATH)
	var job := SaveFile.new(PATH, {"a": 2})
	for i in 3:
		t.check(job.step() and not job.done and not FileAccess.file_exists(PATH + ".new") and FileAccess.get_file_as_bytes(PATH) == before, "no temporary browser file while staging frame %d" % i)
	t.check(job.step() and job.done and SaveFile._load(PATH) == {"a": 2} and SaveFile._load(PATH + ".old") == {"a": 1}, "browser writes the same format with two stable names")
	var f := FileAccess.open(PATH, FileAccess.WRITE)      # the page was closed before the file arrived
	f.store_buffer(before)
	f.close()
	t.check(SaveFile.read(PATH).data == {"a": 2}, "a page closed at once keeps the newest save")
	shelf.held[PATH] = shelf.held[PATH].left(20)
	t.check(SaveFile.read(PATH).data == {"a": 1}, "a damaged copy is not used")
	SaveFile.write(PATH, {"a": 3})
	SaveFile.remove(PATH)
	t.check(SaveFile.read(PATH).state == "none", "a life that ended is gone from the copy too")
	var s := Settings.new("user://late_test.cfg")
	s.progress = {"role": "frog"}
	s.save()
	s.progress = {"role": "frog", "fallen": true}
	s.save()
	var previous := ConfigFile.new()
	t.check(previous.load("user://late_test.cfg.old") == OK and previous.get_value("play","progress") == {"role":"frog"}, "browser settings retain the previous copy")
	DirAccess.rename_absolute("user://late_test.cfg.old", "user://late_test.cfg")
	t.check(Settings.new("user://late_test.cfg").progress.get("fallen", false), "closing the page does not undo a death")
	SaveFile.twin = null
	SaveFile.remove("user://late_test.cfg")

func _files(t) -> void:
	_late(t)
	for f: String in [PATH, PATH + ".old"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	t.check(SaveFile.read(PATH).state == "none", "no file is not an error")
	t.check(SaveFile.write(PATH, {"a": 1}) and SaveFile.write(PATH, {"a": 2}), "a save says that it worked")
	t.check(SaveFile.read(PATH).data == {"a": 2} and SaveFile.read(PATH).state == "ok", "the newest save is read")
	var good := FileAccess.get_file_as_bytes(PATH)
	for bad: String in ["cut", "flip", "empty", "text"]:
		var b := good.duplicate()
		match bad:
			"cut": b = b.slice(0, b.size() / 2)
			"flip": b[b.size() - 3] = b[b.size() - 3] ^ 255
			"empty": b = PackedByteArray()
			"text": b = "}{ not a save".to_utf8_buffer()
		var f := FileAccess.open(PATH, FileAccess.WRITE)
		f.store_buffer(b)
		f.close()
		var r := SaveFile.read(PATH)
		t.check(r.state == "old" and r.data == {"a": 1}, "a damaged save (%s) falls back to the one before" % bad)
	SaveFile.remove(PATH)
	t.check(SaveFile.read(PATH).state == "none", "a life that ended leaves no save to go back to")
	t.check(not SaveFile.write("user://no_such_folder/x.sav", {"a": 1}), "a save that fails says so")
