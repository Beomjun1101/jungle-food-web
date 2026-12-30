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
	settings.progress = snapshot.progress
	_pending = SaveFile.new(_path, snapshot)
	return true

func continue_save() -> bool:
	if _pending == null: return true
	var ok := _pending.step()
	if not _pending.done: return true
	_pending = null
	return _result(settings.save() and ok)

func save() -> bool:
	# Never let a previous autosave overwrite a death, a rise or a page-close save.
	_pending = null
	settings.progress = climb.to_dict()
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

## A separate forest for the speed check and species expedition. Never put
## the title-screen animal or an expedition into the story save.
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
