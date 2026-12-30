class_name Session
extends RefCounted
## Your one real life, on disk and in memory, and the speed check beside it.

var game: Game
var settings: Settings
var climb := Progress.new()       ## your real life; the speed check never touches it
var trouble := ""                 ## "" | "old": the newest save was damaged | "broken": no save could be read | "full": saving fails
var _pending: SaveFile
var _path: String
var _kept: Dictionary = {}        ## your real life and its forest, during the speed check

func _init(g: Game, s: Settings, path := "user://life.sav") -> void:
	game = g
	settings = s
	_path = path

func away() -> bool: return not _kept.is_empty()
func has_life() -> bool: return climb.role != "" and not climb.fallen and (away() or (game.alive and game.progress == climb))

## Goes on with the saved life. Without one, an ocelot stands in the forest behind the start screen.
func open() -> void:
	climb.load_dict(settings.progress)
	var r := SaveFile.read(_path)
	if r.state in ["old", "broken"]: trouble = r.state
	if climb.fallen: game.leave_behind(r.data)
	elif not r.data.is_empty() and game.resume(r.data):
		_own_again()
		return
	game.journal = settings.journal
	if climb.field_kind != "" and not climb.fallen:
		# Fall back to the small settings backup if both save files were lost.
		var id := climb.field_kind
		if game.field_actor != null and game.field_actor.run.playable(game.web, id):
			var x: Variant = game.field_actor
			var base: String = x._prepare(id)
			climb.begin(base, x.run.rank, id)
			game.progress = climb
			game.live_again()
			x.start()
			var fallback := LifeState.part(settings.progress, "goal")
			if fallback.get("task") in x.run.TITLES:
				x.run.task = fallback.task
				x.run.goal = LifeState.num(fallback, "goal", x.run.goal, 1.0, 100.0)
				x.run.score = LifeState.num(fallback, "score", 0.0, 0.0, x.run.goal)
			save()
			return
		climb = Progress.new()
	if climb.role != "" and not climb.fallen:      # from a version that did not save lives
		game.progress = climb
		game.begin()
		save()
	else:
		game.progress = game.practise("ocelot")
		game.begin()
		game.alive = true

func _own_again() -> void:
	climb = game.progress
	for k: String in game.journal: if not settings.journal.has(k) or settings.journal[k].eaten < game.journal[k].eaten or settings.journal[k].get("seen", 0) < game.journal[k].get("seen", 0): settings.journal[k] = game.journal[k]
	game.journal = settings.journal

## Every component of the snapshot belongs to the same game step. Serializing,
## compressing and flushing it may span several subsequent frames, even on Web.
func autosave() -> bool:
	if _pending != null: return continue_save()
	if not has_life() or away(): return save()
	var snapshot := game.state()
	_record(snapshot.progress)
	_pending = SaveFile.new(_path, snapshot)
	return true

func continue_save() -> bool:
	if _pending == null: return true
	var ok := _pending.step()
	if not _pending.done: return true
	_pending = null
	return _result(settings.save() and ok)

func _record(progress: Dictionary) -> void:
	settings.progress = progress.duplicate(true)
	if game.using_field_body and game.field_actor != null:
		var r: Variant = game.field_actor.run
		settings.progress.goal = {"task": r.task, "score": r.score, "goal": r.goal}
	elif away() and _kept.life.has("field"):
		var f: Dictionary = _kept.life.field
		settings.progress.goal = {"task": f.task, "score": f.score, "goal": game.field_actor.run.goal}

func save() -> bool:
	# Never let a previous autosave overwrite a death, a rise or a page-close save.
	_pending = null
	_record(climb.to_dict())
	var ok := settings.save()
	if away():
		if climb.role != "" and not climb.fallen: ok = SaveFile.write(_path, whole()) and ok
	elif climb.fallen:
		SaveFile.remove(_path)          # no earlier self to go back to
		ok = SaveFile.write(_path, game.state()) and ok
	elif has_life(): ok = SaveFile.write(_path, game.state()) and ok
	return _result(ok)

func _result(ok: bool) -> bool:
	if not ok: trouble = "full"
	elif trouble == "full": trouble = ""
	return ok

## The life that waits, as it goes on disk.
func whole() -> Dictionary:
	var d: Dictionary = _kept.life.duplicate()
	d["forest"] = _kept.forest_itself.to_dict()
	return d

## Only a speed check or a developer test needs a separate forest.
func practise(r: String) -> void:
	if _pending != null: save()
	if not away(): _kept = game.park()
	game.fresh()
	game.journal = settings.journal.duplicate(true)
	game.progress = game.practise(r)
	game.begin()

func home() -> void:
	if not away(): return
	var k := _kept
	_kept = {}
	if not climb.fallen and game.resume(k):
		if climb.role != "": _own_again()
		else:
			game.progress.practice = true
			game.journal = settings.journal
	else:
		game.come_back(k)
		game.journal = settings.journal
		game.progress = climb if climb.role != "" else game.practise("ocelot")

## Every playable body shares one stage gate and a single weighted draw.
func next_rank() -> int:
	if climb.role == "" or climb.fallen: return 1
	if not has_life() or away(): return 0
	if game.using_field_body:
		if game.field_actor.run.health <= 0.0: return 0
		return game.field_actor.run.next_stage()
	if climb.stage() not in ["ready", "legend"]: return 0
	return climb.rank() % Roles.MAX_RANK + 1

func draw_birth() -> String:
	var tier := next_rank()
	if tier == 0 or game.field_actor == null or away(): return ""
	_pending = null
	var x: Variant = game.field_actor
	var id: String = x.run.draw(tier)
	var group: String = game.web.kinds[id].group
	if game.using_field_body: x.release()
	if tier == 1 and not climb.fallen and climb.rank() == Roles.MAX_RANK: climb.legends += 1
	if Roles.ALL.has(group) and Roles.ALL[group].kind == id:
		climb.begin(group, tier)
	else:
		var habitat: String = x._prepare(id)
		climb.begin(habitat, tier, id)
	game.progress = climb
	game.journal = settings.journal
	game.live_again()
	if climb.field_kind != "": x.start()
	if not game.journal.has(id): game.meet(id)
	save()
	return id

## A stale draw must not replace the current body or revive a fallen animal.
func live_as(r: String) -> void:
	home()
	if r not in climb.choices(): return
	if climb.stage() in ["ready", "legend"] and not climb.fallen: climb.rise(r)
	else: climb.begin(r)
	game.journal = settings.journal
	game.progress = climb
	game.live_again()
	save()

## Lives as p from now on (for the tools that take pictures and measure).
func start(p: Progress) -> void:
	_pending = null
	home()
	climb = p
	game.progress = p
	game.live_again()
