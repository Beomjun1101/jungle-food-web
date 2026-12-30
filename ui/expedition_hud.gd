extends Control
## A single goal and the controls of this life. Only the compass icon warns of
## a nearby hunter. It points up when the animal is straight ahead.

const INK := Hud.INK
const LEAF := Color("bce594")
const GOLD := Color("efbd70")
const DANGER := Color("ff735f")
const DARK := Color(0.027, 0.067, 0.053, 0.83)
const TRACK := Color(0.9, 1.0, 0.95, 0.18)

var _font: Font
var _run: Variant
var _warning := INF
var _message := ""
var _grabbed := false
var _plate := StyleBoxFlat.new()
var _keys := StyleBoxFlat.new()
var _last := ""
var _help_until := 0.0
var _tips := []
var _title := ""
var _goal := ""
var _width := 0.0

func setup(font: Font) -> void:
	_font = font
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_plate.bg_color = DARK
	_plate.set_corner_radius_all(7)
	_keys.bg_color = Color(0.83, 0.94, 0.76, 0.13)
	_keys.set_corner_radius_all(4)

func refresh(run: Variant, warning: float, message: String, grabbed: bool) -> void:
	_run = run
	_warning = warning
	_message = message
	_grabbed = grabbed
	if run != null and run.kind != "":
		var key := "%s/%s/%s/%s/%s/%s" % [run.kind, run.task, run.carrying, run.inside_nest, run.caste, TranslationServer.get_locale()]
		if key != _last or run.elapsed == 0.0:
			_last = key
			_help_until = run.elapsed + 8.0
			_title = Say.t(run.web.kinds[run.kind].name)
			if run.caste != "": _title += " · " + Say.t(run.CASTES[run.caste])
			_goal = Say.t(run.TITLES[run.task])
			_width = maxf(314.0, maxf(_measure(_title, 18) + 112.0, _measure(_goal, 15) + 136.0))
			if run.inside_nest:
				var labels := Say.t("Food store") + " 99   " + Say.t("Clutches") + " 99    G  >  " + Say.t(run.CASTES[run.next_caste()])
				_width = maxf(_width, _measure(labels, 14) + 32.0)
			_tips = _controls(run)
		# Leave the mouth and carried food clear as soon as the player acts.
		if not run.inside_nest and (run.wait > 0.0 or run.cd > 0.0): _help_until = 0.0
	queue_redraw()

func _surface(run: Variant) -> bool:
	return TinyShapes.has(run.kind) and TinyShapes.place_of(run.kind) == "top"

func _controls(run: Variant) -> Array:
	var keys := [["Mouse", "Look around"]]
	keys.append(["WASD", "Move"])
	if run.inside_nest:
		var mother: bool = run.caste == run.mother(run.kind)
		keys.append(["E", "Lay eggs" if mother else ("Tend nest" if run.caste == "worker" else "Call guards")])
		if not mother: keys.append(["F", "Leave burrow"])
		keys.append(["G", "Switch ant"])
	else:
		keys.append(["Shift", "Sprint"])
		if run.web.species[run.group].group == "bird":
			keys.append_array([["Space", "Take flight"], ["C", "Land or perch"]])
		elif run.style in ["fly", "swim", "drift"]:
			if not _surface(run): keys.append_array([["Space", "Ascend"], ["C", "Descend"]])
		elif run.style == "climb":
			keys.append_array([["Space", "Climb near a tree"], ["C", "Descend"]])
		else: keys.append_array([["Space", "Jump"], ["C", "Crouch"]])
		if run.style == "drift": keys.append_array([["E", "Absorb"], ["Q", "Divide"]])
		else:
			if run.caste == "" or run.caste == "worker": keys.append(["E", "Deliver" if run.carrying else "Forage"])
			keys.append_array([["Click", "Attack"], ["Q", "Shield"]])
			if run.style == "colony": keys.append(["F", "Ant nest"])
	var tips := []
	for pair: Array in keys:
		var key: String = Say.t(pair[0]) if pair[0] in ["Mouse", "Space", "Click"] else pair[0]
		var action := Say.t(pair[1])
		var w := _measure(key, 14) + 14.0
		tips.append([key, action, w, w + _measure(action, 14) + 8.0])
	return tips

func _measure(text: String, fs: int) -> float:
	return _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x

func _text(x: float, y: float, text: String, fs := 15, colour := INK) -> void:
	draw_string(_font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, colour)

func _meter(x: float, y: float, w: float, amount: float, tint: Color) -> void:
	draw_rect(Rect2(x, y, w, 4), TRACK)
	draw_rect(Rect2(x, y, w * clampf(amount, 0.0, 1.0), 4), tint)

func _progress() -> String:
	var ratio := "%d/%d" % [int(_run.score), int(_run.goal)]
	match _run.task:
		"dive", "soar", "skim": return Say.t("%d/%d s" % [int(_run.score), int(_run.goal)])
		"roam", "climb": return "%.1f/%d m" % [floorf(_run.score * 10.0) / 10.0, int(_run.goal)]
	return ratio

func _status() -> void:
	var stage := Say.t("Stage %d" % _run.rank)
	var inner := _width - 30.0
	var right := 35.0 + inner
	var done: bool = _run.finished() and _run.health > 0
	var rows := 148 if done else 111
	if _run.inside_nest: rows += 32
	draw_style_box(_plate, Rect2(20, 20, _width, rows))
	_text(35, 46, _title, 18)
	_text(right - _measure(stage, 14), 46, stage, 14, GOLD)
	var needs := [["health", _run.health, DANGER], ["strength", _run.energy, GOLD]]
	if _run.air_time > 0.0:
		needs.append(["air",_run.air,DANGER if _run.air < 0.25 else Hud.BLUE])
	var part := (inner + 16.0) / needs.size()
	for i in needs.size():
		var x := 35.0 + part * i
		var need: Array = needs[i]
		Icons.draw(self, need[0], Vector2(x + 7, 65), 8, need[2])
		_meter(x + 21.0, 63, part - 37.0, need[1], need[2])
	Icons.draw(self, "done" if _run.finished() else "open", Vector2(41, 93), 7, LEAF)
	_text(55, 99, _goal)
	var count := _progress()
	_text(right - _measure(count, 14), 99, count, 14, LEAF)
	_meter(35, 111, inner, _run.score / _run.goal, LEAF)
	if done:
		draw_style_box(_keys, Rect2(35, 126, 54, 27))
		_text(44, 145, "Enter", 14, LEAF)
		_text(99, 145, Say.t("Begin a new expedition" if _run.rank == Roles.MAX_RANK else "Advance to the next stage"), 15)
	if _run.inside_nest:
		var y := rows + 3.0
		var stock := "%s %d   %s %d" % [Say.t("Food store"), _run.stores, Say.t("Clutches"), _run.eggs]
		_text(35, y, stock, 14)
		var next := "G  >  " + Say.t(_run.CASTES[_run.next_caste()])
		_text(right - _measure(next,14), y, next, 14, LEAF)
		var remaining: float = _run.nest_wait if _run.caste == _run.mother(_run.kind) else _run.patrol
		var period := 15.0 if _run.caste == _run.mother(_run.kind) else 12.0
		if remaining > 0.0: _meter(35,y + 6.0,inner,remaining/period,GOLD)
	var leave := Say.t("Leave expedition")
	var edge := size.x - _measure(leave, 14) - 86.0
	var journal := Say.t("Status and quests")
	var left := edge - _measure(journal, 14) - 45.0
	if left < maxf(right + 26, size.x * 0.5 + 36): left = edge
	draw_style_box(_plate, Rect2(left, 20, size.x - left - 20, 36))
	if left < edge:
		_text(left + 12, 43, "J", 14, LEAF)
		_text(left + 30, 43, journal, 14)
	_text(edge + 12, 43, "Esc", 14, LEAF)
	_text(edge + 53, 43, leave, 14)

func _hazard() -> void:
	var at := Vector2(size.x * 0.5, 36)
	var way := Vector2.UP.rotated(_warning)
	var side := way.orthogonal() * 7.0
	var base := at + way * 18.0
	draw_circle(at, 22, DARK, true, -1, true)
	draw_circle(at, 19, DANGER, false, 2.0, true)
	draw_colored_polygon([base - side, at + way * 30.0, base + side], DANGER)
	Icons.draw(self, "danger", at + Vector2.UP, 13, DANGER)

func _key_row(start: int, end: int, y: float) -> void:
	var w := 12.0
	for i in range(start, end): w += _tips[i][3] + 16.0
	var x := floorf((size.x - w) * 0.5)
	draw_style_box(_plate, Rect2(x, y, w, 42))
	x += 14.0
	for i in range(start, end):
		var tip: Array = _tips[i]
		draw_style_box(_keys, Rect2(x, y + 8, tip[2], 26))
		_text(x + 7, y + 26, tip[0], 14, LEAF)
		_text(x + tip[2] + 8, y + 26, tip[1], 14)
		x += tip[3] + 16.0

func _note(msg: String, y: float, tint: Color) -> void:
	var line := Say.t(msg)
	var w := _measure(line, 18)
	var x := (size.x - w) * 0.5
	draw_style_box(_plate, Rect2(x - 20.0, y - 30.0, w + 40.0, 46.0))
	_text(x, y, line, 18, tint)

func _draw() -> void:
	if _font == null or _run == null or _run.kind == "": return
	_status()
	if _run.health <= 0:
		_note("Life ended. Press Enter to try again.", size.y * 0.5, DANGER)
		return
	if is_finite(_warning): _hazard()
	if not _run.inside_nest and _run.style != "drift" and _grabbed: Hud.draw_cross(self, size * 0.5)
	var w := 12.0
	for tip: Array in _tips: w += tip[3] + 16.0
	var y := size.y - 60.0
	if _run.elapsed >= _help_until:
		y += 34
	elif w <= size.x - 32.0: _key_row(0, _tips.size(), y)
	else:
		var split := floori(_tips.size() * 0.5)
		_key_row(split, _tips.size(), y)
		y -= 46.0
		_key_row(0, split, y)
	if not _grabbed: _note("Click this window to go on.", size.y * 0.5, INK)
	elif _run.air_time > 0.0 and _run.air < 0.25: _note("Hold Space to surface for air.", y - 32.0, DANGER)
	elif _message != "" and (_run.inside_nest or _run.pulse <= 0.0): _note(_message, y - 32.0, INK)
