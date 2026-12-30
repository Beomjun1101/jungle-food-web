class_name Settings
extends RefCounted
## What the player chose, and the species they have met. A damaged file only means defaults.

var quality := 1
var mouse := 1.0
var volume := 0.8
var calm := false                 ## less motion: no turning, shaking or bobbing of the view
var outline := true              ## a line round everything you can eat
var map := true                   ## the small round map
var journal: Dictionary = {}
var progress: Dictionary = {}     ## the climb: see Progress
var language := ""                ## "en" or "ko"; empty: what the computer speaks
var checked := ""                 ## result of the speed check; empty until it has run
var taught: Array = []            ## animals whose first lessons you have had
var _path: String

func _init(path := "user://settings.cfg") -> void:
	_path = path
	var c := ConfigFile.new()
	var text := SaveFile.shelved(path)
	if text != "" and c.parse(text) == OK and c.has_section("play"): pass
	elif not FileAccess.file_exists(path) or c.load(path) != OK or not c.has_section("play"):
		c = ConfigFile.new()          # the one before
		if not FileAccess.file_exists(path + ".old") or c.load(path + ".old") != OK: return
	quality = int(_number(c, "quality", 1.0, 0.0, 2.0))
	mouse = _number(c, "mouse", 1.0, 0.2, 3.0)
	volume = _number(c, "volume", 0.8, 0.0, 1.0)
	var m: Variant = c.get_value("play", "calm", false)
	calm = m if m is bool else false
	for k: String in ["outline", "map"]:
		var x: Variant = c.get_value("play", k, true)
		set(k, x if x is bool else true)
	_more(c)
	var j: Variant = c.get_value("play", "journal", {})
	if j is Dictionary:
		for k: Variant in j:
			if k is String and j[k] is Dictionary and j[k].get("eaten") is int: journal[k] = LifeState._note(j[k])

func _more(c: ConfigFile) -> void:
	var p: Variant = c.get_value("play", "progress", {})
	if p is Dictionary: progress = p
	var r: Variant = c.get_value("play", "checked", "")
	if r is String: checked = r
	var l: Variant = c.get_value("play", "language", "")
	if l is String and l in ["en", "ko"]: language = l
	var t: Variant = c.get_value("play", "taught", [])
	if t is Array: taught = t.filter(func(x: Variant) -> bool: return x is String and Roles.ALL.has(x))

func _number(c: ConfigFile, key: String, normal: float, low: float, high: float) -> float:
	var v: Variant = c.get_value("play", key, normal)
	if not (v is float or v is int) or is_nan(float(v)): return normal
	return clampf(float(v), low, high)

func save() -> bool:
	var c := ConfigFile.new()
	for k: String in ["quality", "mouse", "volume", "calm", "outline", "map", "language", "journal", "progress", "taught", "checked"]: c.set_value("play", k, get(k))
	var now := ConfigFile.new()
	var keep := FileAccess.file_exists(_path) and now.load(_path) == OK and now.has_section("play")
	if SaveFile.twin != null:
		var text := c.encode_to_text()
		var previous := FileAccess.get_file_as_bytes(_path) if keep else PackedByteArray()
		if not SaveFile.store_page(_path, text.to_utf8_buffer(), previous): return false
		SaveFile.shelve(_path, text)
		return true
	if c.save(_path + ".new") != OK: return false
	if keep: DirAccess.rename_absolute(_path, _path + ".old")
	if DirAccess.rename_absolute(_path + ".new", _path) != OK: return false
	return true
