class_name Guide
extends Control
## The field guide: one line for each of the 411 species. What you have not met stays a secret,
## with a hint where to look.

signal show_in_web(group: String)

const INK := WebView.INK
const DIM := WebView.DIM
const PLACES := {"forest": "forest floor", "canopy": "tree tops", "water": "rivers", "flooded": "flooded forest", "clearing": "clearings"}
const ACTIVE := {"day": "by day", "night": "at night", "dusk": "at dawn and dusk", "any": "day and night"}
const SORTS := [["name", "Name"], ["seen", "Most met"], ["eaten", "Most eaten"], ["new", "Newest"], ["size", "Largest"]]
const ONLY := [["all", "All"], ["met", "Met"], ["eaten", "Eaten"], ["secret", "Not met"]]

var web: FoodWeb
var plants: PlantLibrary
var journal: Dictionary = {}
var group := ""                  ## one kind of life, or all of them
var only := "all"
var sort := "name"
var query := ""
var chosen := ""
var _title := Label.new()
var _bar := ProgressBar.new()
var _search := LineEdit.new()
var _list := ItemList.new()
var _page := RichTextLabel.new()
var _portrait := Portrait.new()
var _to_web := Button.new()
var _chips: Array = []           ## [button, what it stands for, its value]
var _ids: Array = []
var _ready_ := false

func setup(w: FoodWeb, library: PlantLibrary) -> void:
	web = w
	plants = library
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var edge := MarginContainer.new()
	edge.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for m: String in ["left", "right"]: edge.add_theme_constant_override("margin_" + m, 36)
	for m: String in ["top", "bottom"]: edge.add_theme_constant_override("margin_" + m, 26)
	add_child(edge)
	var both := HBoxContainer.new()
	both.add_theme_constant_override("separation", 30)
	edge.add_child(both)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.15
	left.add_theme_constant_override("separation", 7)
	both.add_child(left)
	_title.add_theme_font_size_override("font_size", 28)
	left.add_child(_title)
	_bar.max_value = 1.0
	_bar.step = 0.001
	_bar.show_percentage = false
	_bar.custom_minimum_size.y = 5
	left.add_child(_bar)
	var top := HBoxContainer.new()
	left.add_child(top)
	_search.placeholder_text = "Search a name"
	_search.custom_minimum_size.x = 200
	_search.size_flags_horizontal = SIZE_EXPAND_FILL
	_search.text_changed.connect(func(t: String) -> void:
		query = t.strip_edges()
		_fill())
	top.add_child(_search)
	for o: Array in ONLY: _chip(top, o[1], "only", o[0])
	var kinds := HFlowContainer.new()
	kinds.add_theme_constant_override("h_separation", 4)
	kinds.add_theme_constant_override("v_separation", 2)
	left.add_child(kinds)
	_chip(kinds, "Everything", "group", "")
	for c: String in WebView.NAMES: if c != "dead": _chip(kinds, {"invertebrate": "Insects and small life"}.get(c, WebView.NAMES[c]), "group", c)
	var by := HBoxContainer.new()
	left.add_child(by)
	var l := Label.new()
	l.text = "Order"
	l.add_theme_color_override("font_color", DIM)
	l.add_theme_font_size_override("font_size", 14)
	by.add_child(l)
	for o: Array in SORTS: _chip(by, o[1], "sort", o[0])
	_list.size_flags_vertical = SIZE_EXPAND_FILL
	_list.add_theme_font_size_override("font_size", 15)
	_list.add_theme_color_override("guide_color", Color(1, 1, 1, 0.0))
	_list.item_selected.connect(func(i: int) -> void: choose(_ids[i]))
	left.add_child(_list)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	both.add_child(right)
	_portrait.custom_minimum_size.y = 210
	_portrait.size_flags_vertical = SIZE_EXPAND_FILL
	_portrait.size_flags_stretch_ratio = 0.8
	right.add_child(_portrait)
	_page.bbcode_enabled = true
	_page.size_flags_vertical = SIZE_EXPAND_FILL
	_page.size_flags_stretch_ratio = 1.2
	_page.meta_clicked.connect(func(m: Variant) -> void: _follow(str(m)))
	right.add_child(_page)
	var foot := HBoxContainer.new()
	right.add_child(foot)
	_to_web.text = "Show in the food web"
	_to_web.pressed.connect(func() -> void: if chosen != "": show_in_web.emit(web.kinds[chosen].group))
	foot.add_child(_to_web)
	var close := Label.new()
	close.text = "G closes this"
	close.add_theme_color_override("font_color", DIM)
	close.add_theme_font_size_override("font_size", 14)
	foot.add_child(close)
	_ready_ = true

func _chip(box: Container, t: String, what: String, value: String) -> void:
	var b := Button.new()
	b.text = t
	b.focus_mode = FOCUS_NONE
	b.add_theme_font_size_override("font_size", 14)
	b.pressed.connect(func() -> void:
		set(what, value)
		_fill())
	box.add_child(b)
	_chips.append([b, what, value])

func open(notes: Dictionary) -> void:
	journal = notes
	_fill()
	if chosen == "" or not journal.has(chosen):
		var best := ""
		for k: String in journal: if web.kinds.has(k): best = k      # the newest
		choose(best if best != "" else _ids[0] if not _ids.is_empty() else "")
	else: choose(chosen)

func typing() -> bool: return _search.has_focus()

func known(id: String) -> bool: return journal.has(id)
func _life(k: Dictionary) -> String: return web.species[k.group].group
func _note(id: String, what: String) -> int: return journal.get(id, {}).get(what, 0)
func seen(id: String) -> int: return maxi(_note(id, "seen"), 1) if known(id) else 0

## The species that fit what you asked for, in the order you asked for.
func rows() -> Array:
	var words := query.to_lower()
	var out := []
	for k: Dictionary in web.kinds.values():
		var met := known(k.id)
		if group != "" and _life(k) != group: continue
		if only == "met" and not met or only == "eaten" and _note(k.id, "eaten") == 0 or only == "secret" and met: continue
		if words != "" and not (met and (WebView._holds(k.name, words) or k.sci.to_lower().contains(words))) and not WebView._holds(_many(k.group), words): continue
		out.append(k)
	var when := {}
	for id: String in journal: when[id] = when.size() + 1
	var worth := func(k: Dictionary) -> float:
		match sort:
			"seen": return seen(k.id)
			"eaten": return _note(k.id, "eaten")
			"new": return when.get(k.id, 0)
			"size": return float(k.get("kg", 0.0)) if known(k.id) else -1.0
		return 1.0 if known(k.id) else 0.0
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var x: float = worth.call(a)
		var y: float = worth.call(b)
		if x != y: return x > y
		var m := Say.t(a.name if known(a.id) else _many(a.group))
		var n := Say.t(b.name if known(b.id) else _many(b.group))
		return m < n if m != n else a.id < b.id)
	return out

func _many(g: String) -> String: return WebView.MANY.get(g, web.species[g].name)

func progress_text() -> String:
	var n := 0
	var ate := 0
	for k: String in journal:
		if not web.kinds.has(k): continue
		n += 1
		if _note(k, "eaten") > 0: ate += 1
	return "Field guide: %d of %d species met, %d eaten" % [n, web.kinds.size(), ate]

func _fill() -> void:
	if not _ready_: return
	_title.text = progress_text()
	_bar.value = journal.size() / float(web.kinds.size())
	for c: Array in _chips:
		c[0].modulate.a = 1.0 if get(c[1]) == c[2] else 0.5
		if c[1] == "group" and c[2] != "":
			var all := web.kinds.values().filter(func(k: Dictionary) -> bool: return _life(k) == c[2])
			c[0].tooltip_text = "%d of %d met" % [all.filter(func(k: Dictionary) -> bool: return known(k.id)).size(), all.size()]
	_list.clear()
	_ids.clear()
	for k: Dictionary in rows():
		var met := known(k.id)
		var t: String = k.name if met else "Not met yet: one of the %s" % _low(_many(k.group))
		if met and (seen(k.id) > 1 or _note(k.id, "eaten") > 0): t += "    met %d" % seen(k.id) + (", eaten %d" % _note(k.id, "eaten") if _note(k.id, "eaten") > 0 else "")
		var i := _list.add_item(t)
		_list.set_item_custom_fg_color(i, WebView.COLORS[_life(k)] if met else Color(DIM, 0.6))
		_ids.append(k.id)
		if k.id == chosen: _list.select(i)
	if _ids.is_empty():
		_list.add_item("Nothing here yet", null, false)
	if chosen not in _ids: choose(_ids[0] if not _ids.is_empty() else "")       # the page always shows something from the list

func _low(t: String) -> String: return t.substr(0, 1).to_lower() + t.substr(1)

func choose(id: String) -> void:
	chosen = id
	_to_web.disabled = id == ""
	if id == "":
		_portrait.visible = false
		_page.text = "[color=#a9b8a2]%s[/color]" % "No species fits this search."
		return
	_page.text = text_of(id)
	_page.scroll_to_line(0)
	_portrait.visible = known(id)
	if _portrait.visible and is_inside_tree(): _portrait.show_kind(id, plants)
	var at := _ids.find(id)
	if at >= 0:
		_list.select(at)
		_list.ensure_current_is_visible()

func text_of(id: String) -> String:
	var k: Dictionary = web.kinds[id]
	var s: Dictionary = web.species[k.group]
	var tone: String = WebView.COLORS[s.group].to_html(false)
	var where: Array = [k.in] if k.has("in") else s.habitats
	var lives := ", ".join(where.map(func(h: String) -> String: return PLACES.get(h, h)))
	var when: String = ACTIVE.get(s.get("active", ""), "") if s.kind == "animal" else ""
	if not known(id):
		var hint := "[font_size=22]Not met yet[/font_size]\n[color=#a9b8a2]One of the %s.\nLook here: %s.%s[/color]\n\n" % [_low(_many(k.group)), lives, "\nActive " + when + "." if when != "" else ""]
		return hint + "[color=#a9b8a2]%s[/color]" % ("Too small to see. Drink from the river to meet it." if TinyShapes.has(id) and TinyShapes.place_of(id) == "lens" else "Look at one closely to learn its name." if s.kind == "animal" or TinyShapes.has(id) else "Eat it, or meet an animal that does.")
	var t := "[font_size=24]%s[/font_size]\n[color=#%s][i]%s[/i][/color]\n" % [k.name, tone, k.sci.replace(" ", "\u00a0")]       # a Latin name is never translated
	t += "%s.\n" % str(k.difference).trim_suffix(".")
	t += "[color=#a9b8a2]%s: %s[/color]\n\n" % [_many(k.group), s.fact]
	t += "[b]Lives in[/b]  %s" % lives
	if when != "": t += "     [b]Active[/b]  %s" % when
	if TinyShapes.has(id): t += "\n[b]Length[/b]  %s" % ("Seen through a microscope" if TinyShapes.place_of(id) == "lens" else _long(TinyShapes.size_of(id)))
	if k.has("kg"): t += "\n[b]Weight[/b]  %s" % _weight(k.kg)
	t += "\n[b]Met[/b]  %d %s     [b]Eaten[/b]  %d\n\n" % [seen(id), "time" if seen(id) == 1 else "times", _note(id, "eaten")]
	t += _links("Eats", web.eats(k.group).filter(func(l: Dictionary) -> bool: return web.takes(id, l)), "food", "Sunlight, water and soil" if s.kind == "producer" else "Falls from the living forest")
	t += _links("Eaten by", web.eaten_by(k.group), "eater", "Nothing hunts it")
	return t

func _long(m: float) -> String: return "%.1f m" % m if m >= 1.0 else ("%.0f cm" % (m * 100.0) if m >= 0.03 else ("%.0f mm" % (m * 1000.0) if m >= 0.0015 else "%.1f mm" % (m * 1000.0)))
func _weight(kg: float) -> String: return "%.0f kg" % kg if kg >= 10.0 else ("%.1f kg" % kg if kg >= 1.0 else ("%.0f g" % (kg * 1000.0) if kg >= 0.001 else "less than 1 g"))

func _links(title: String, all: Array, key: String, none: String) -> String:
	if all.is_empty(): return "[b]%s[/b]  [color=#a9b8a2]%s[/color]\n" % [title, none]
	var sorted := all.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.pref > b.pref)
	return "[b]%s[/b]  %s\n" % [title, ", ".join(sorted.map(func(l: Dictionary) -> String: return "[url=%s][color=#%s]%s[/color][/url]" % [l[key], WebView.COLORS[web.species[l[key]].group].to_html(false), _low(_many(l[key]))]))]

## A link goes to a species of that group: one you know, if there is one.
func _follow(g: String) -> void:
	group = ""
	only = "all"
	query = ""
	_search.text = ""
	var all := web.kinds_of(g)
	if all.is_empty():
		show_in_web.emit(g)
		return
	var best: Dictionary = all[0]
	for k: Dictionary in all: if known(k.id) and not known(best.id): best = k
	chosen = best.id
	_fill()
	choose(best.id)
