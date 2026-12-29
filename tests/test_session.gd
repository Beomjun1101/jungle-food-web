extends RefCounted
## What a player could try: refresh, practice, quit at the last moment. Nothing may heal, repeat or be lost.
const SET := "user://test_session.cfg"
const LIFE := "user://test_session.sav"
var _g: Game

func _open(luck := 5) -> Session:
	if _g != null: _g.free()
	_g = Game.new()
	_g.setup(7, 0, luck)
	var s := Session.new(_g, Settings.new(SET), LIFE)
	s.open()
	return s

func _clean() -> void:
	SaveFile.remove(LIFE)
	SaveFile.remove(SET)

func run(t) -> void:
	_clean()
	# somebody new
	var s := _open()
	t.check(not s.has_life() and s.climb.role == "" and s.trouble == "", "a newcomer has no life yet")
	s.live_as("puma")
	t.check(not s.has_life() and s.climb.role == "", "a first birth cannot skip to the top rank")
	s.practise("jaguar")
	for i in 5: _g.step(0.05)
	s.home()
	t.check(not s.has_life() and s.settings.journal.is_empty() and s.save(), "practice before the first life leaves nothing behind")
	s.live_as("frog")
	t.check(s.has_life() and _g.player.role == "frog" and not _g.progress.practice, "the first life begins")
	for i in 20: _g.step(0.05)
	_g.meet("panthera_onca", false)
	_g.player.animal().health = 0.4
	_g.player.poison = 0.1
	var body := _g.player.id
	s.live_as("agouti")
	t.check(_g.player.id == body and _g.player.animal().health == 0.4, "a premature rise cannot heal or replace the living animal")
	# A staged save must capture one instant and keep the last complete file until publication.
	var old_health: float = SaveFile.read(LIFE).data.player.health
	t.check(s.autosave(), "begin an autosave")
	_g.player.animal().health = 0.3
	for step in 3:
		t.check(s.continue_save() and SaveFile.read(LIFE).data.player.health == old_health, "the old file survives autosave stage %d" % step)
	t.check(s.continue_save() and is_equal_approx(SaveFile.read(LIFE).data.player.health, 0.4), "the complete snapshot replaces the old life atomically")
	s.autosave()
	for step in 3: s.continue_save()
	_g.player.animal().health = 0.4
	var at := _g.world.global_xz(_g.player.pos)
	t.check(s.save(), "saving works")
	t.check(s.continue_save() and is_equal_approx(SaveFile.read(LIFE).data.player.health, 0.4), "an old pending snapshot cannot overwrite a pause or quit")
	# refresh
	s = _open(77)
	t.check(s.has_life() and is_equal_approx(_g.player.animal().health, 0.4) and is_equal_approx(_g.player.poison, 0.1) and _g.world.global_xz(_g.player.pos).distance_to(at) < 0.5, "a refresh neither heals nor moves you")
	t.check(_g.journal.has("panthera_onca") and s.settings.journal.has("panthera_onca"), "the field guide is still there")
	# practice, and a speed check in the middle of it
	var hour := _g.cycle.hour
	s.practise("ocelot")
	t.check(_g.progress.practice and _g.journal.has("panthera_onca"), "in practice you can read your own field guide")
	_g.skip_to(23.0)
	_g.meet("eunectes_murinus", true)
	s.practise("caiman")
	t.check(_g.player.role == "caiman" and _g.player.animal().health == 1.0, "another practice animal starts fresh")
	t.check(s.save(), "saving during practice is safe")
	var crash := SaveFile.read(LIFE)
	t.check(crash.data.player.role == "frog" and is_equal_approx(crash.data.player.health, 0.4), "closing the game in practice still keeps your real life")
	_g.eco_of(_g.player.id).kill(_g.player.id, "blackcaiman")
	_g.step(0.05)
	s.home()
	t.check(s.has_life() and _g.alive and _g.player.role == "frog" and is_equal_approx(_g.player.animal().health, 0.4) and is_equal_approx(_g.cycle.hour, hour), "dying in practice changes nothing at home")
	t.check(not s.settings.journal.has("eunectes_murinus") and not _g.journal.has("eunectes_murinus"), "practice writes nothing into your field guide")
	s.home()
	t.check(_g.player.role == "frog", "going home twice does no harm")
	# death always sends the next draw back to rank one
	s.climb.growth = 1.0
	s.autosave()
	for step in 3: s.continue_save()
	_g.eco_of(_g.player.id).kill(_g.player.id, "viper")
	_g.step(0.05)
	s.save()
	s.continue_save()
	t.check(SaveFile.read(LIFE).data.progress.fallen, "a queued save cannot undo death")
	t.check(s.climb.fallen and not s.has_life(), "you are dead")
	s = _open(8)
	t.check(s.climb.fallen and not s.has_life() and s.climb.choices() == Roles.of_rank(1), "a refresh after death does not bring you back")
	s.live_as("otter")
	t.check(s.climb.fallen and not s.has_life(), "a stale draw cannot skip ranks after death")
	s.live_as("piranha")
	t.check(s.has_life() and _g.player.role == "piranha" and _g.player.bleeding == 0.0 and _g.player.poison == 0.0 and _g.player.animal().health == 1.0, "a new life starts healthy")
	s.save()
	# the newest file is damaged
	s.save()
	var f := FileAccess.open(LIFE, FileAccess.WRITE)
	f.store_string("rubbish")
	f.close()
	s = _open(9)
	t.check(s.has_life() and s.trouble == "old", "a damaged save falls back, and says so")
	# an older version of the game kept only your rank and quests
	SaveFile.remove(LIFE)
	_clean()
	var old := Settings.new(SET)
	var p := Progress.new(1)
	p.begin("ocelot")
	p.growth = 0.7
	old.progress = p.to_dict()
	old.progress.erase("rank_count")
	old.progress.best = 3
	old.journal = {"ara_macao": {"eaten": 0}}
	old.save()
	s = _open(10)
	t.check(s.has_life() and _g.player.role == "ocelot" and s.climb.rank() == 4 and s.climb.best == 4 and s.climb.goals() == p.goals() and is_equal_approx(s.climb.growth, 0.7) and _g.journal.size() == 1, "a save from the older version goes on: same animal, growth and field guide")
	t.check(SaveFile.read(LIFE).state == "ok", "and is written in the new form at once")
	s = _open(11)
	t.check(s.climb.rank() == 4 and s.climb.best == 4 and s.climb.goals() == p.goals(), "loading a second time keeps the same goals and rank")
	# nowhere to write
	var bad := Session.new(_g, Settings.new("user://no_folder/x.cfg"), "user://no_folder/x.sav")
	bad.climb = s.climb
	t.check(not bad.save() and bad.trouble == "full", "when saving is impossible you are told")
	_g.free()
	_clean()
