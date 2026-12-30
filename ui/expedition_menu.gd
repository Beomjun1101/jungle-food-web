extends Control
## The expedition catalogue is independent of the field guide. It never reads
## the player's journal or grants a sighting for looking at a portrait.

signal selected(kind: String)
signal closed

const Run := preload("res://sim/expedition.gd")
const CATEGORIES := {"": "All", "invertebrate": "Insects and small life", "decomposer": "Water microbes"}
const INK := WebView.INK
const DIM := Color("b5c5b7")
const LEAF := Color("c0e993")
const AMBER := Color("edbd71")

var _web: FoodWeb
var _library: PlantLibrary
var _group := ""
var _chosen := ""
var _search := LineEdit.new()
var _chips := {}
var _count := Label.new()
var _reset := Button.new()
var _list := ItemList.new()
var _index := {}
var _order := []
var _ids := []
var _panel := VBoxContainer.new()
var _portrait := Portrait.new()
var _glow := TextureRect.new()
var _name := Label.new()
var _latin := Label.new()
var _type := Label.new()
var _fact := Label.new()
var _where := Label.new()
var _food := Label.new()
var _play := Button.new()
var _random := Button.new()
var _back := Button.new()
var _empty := Label.new()

func setup(web: FoodWeb, library: PlantLibrary) -> void:
	_web = web
	_library = library
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var dark := ColorRect.new()
	dark.color = Color(0.018, 0.046, 0.035, 0.94)
	add_child(dark)
	dark.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var edge := MarginContainer.new()
	add_child(edge)
	edge.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for side: String in ["left", "right"]: edge.add_theme_constant_override("margin_" + side, 42)
	for side: String in ["top", "bottom"]: edge.add_theme_constant_override("margin_" + side, 26)
	var page := VBoxContainer.new()
	edge.add_child(page)
	page.add_theme_constant_override("separation", 20)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 20)
	page.add_child(heading)
	var title := VBoxContainer.new()
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	heading.add_child(title)
	_label(title, Label.new(), "Species expedition", 32, INK)
	var info := Label.new()
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label(title, info, "Your main save is unchanged. The expedition ends when you leave.", 16, DIM)
	_button(heading, _random, "Begin at random", AMBER)
	_random.tooltip_text = "Draw a species from the first rank. Some are more likely than others."
	_random.pressed.connect(func() -> void: selected.emit(""))
	_button(heading, _back, "Back", DIM)
	_back.pressed.connect(func() -> void: closed.emit())
	var columns := HBoxContainer.new()
	columns.size_flags_vertical = SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 34)
	page.add_child(columns)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 10)
	columns.add_child(left)
	_catalogue(left)
	var detail := PanelContainer.new()
	detail.size_flags_horizontal = SIZE_EXPAND_FILL
	detail.size_flags_stretch_ratio = 1.24
	detail.add_theme_stylebox_override("panel", _box(Color("152b24"), 24, 18))
	columns.add_child(detail)
	_detail(detail)

func _catalogue(left: VBoxContainer) -> void:
	_search.placeholder_text = "Search by common or scientific name"
	_search.clear_button_enabled = true
	_search.add_theme_font_size_override("font_size", 17)
	_search.add_theme_stylebox_override("normal", _box(Color("1c3028"), 14, 11))
	_search.text_changed.connect(func(_text: String) -> void: _fill())
	_search.text_submitted.connect(func(_text: String) -> void:
		if _chosen != "": _list.grab_focus())
	left.add_child(_search)
	var filters := HFlowContainer.new()
	filters.add_theme_constant_override("h_separation", 4)
	filters.add_theme_constant_override("v_separation", 4)
	left.add_child(filters)
	for group: String in ["", "mammal", "bird", "reptile", "amphibian", "fish", "invertebrate", "decomposer"]:
		var b := Button.new()
		b.text = CATEGORIES.get(group, WebView.NAMES.get(group, ""))
		b.add_theme_font_size_override("font_size", 15)
		b.add_theme_stylebox_override("normal", _box(Color("24372e"), 10, 6))
		b.add_theme_stylebox_override("hover", _box(Color("3a5543"), 10, 6))
		b.add_theme_stylebox_override("pressed", _box(LEAF, 10, 6))
		b.add_theme_color_override("font_pressed_color", Color("132219"))
		b.add_theme_color_override("font_hover_pressed_color", Color("132219"))
		b.toggle_mode = true
		b.pressed.connect(func() -> void:
			_group = group
			_fill())
		filters.add_child(b)
		_chips[group] = b
	var found := HBoxContainer.new()
	left.add_child(found)
	_count.size_flags_horizontal = SIZE_EXPAND_FILL
	_label(found, _count, "", 15, DIM)
	_reset.text = "Clear filters"
	_reset.custom_minimum_size.y = 41
	_reset.add_theme_font_size_override("font_size", 15)
	_reset.add_theme_color_override("font_color", AMBER)
	_reset.pressed.connect(func() -> void: open(_chosen))
	found.add_child(_reset)
	_list.size_flags_vertical = SIZE_EXPAND_FILL
	_list.add_theme_font_size_override("font_size", 17)
	_list.add_theme_constant_override("v_separation", 10)
	_list.add_theme_color_override("guide_color", Color.TRANSPARENT)
	_list.add_theme_stylebox_override("panel", _box(Color(0.03, 0.08, 0.06, 0.5), 10, 10))
	for style: String in ["selected", "selected_focus", "hovered_selected", "hovered_selected_focus"]:
		_list.add_theme_stylebox_override(style, _box(Color("38553e"), 7, 4))
	_list.item_selected.connect(func(i: int) -> void: _choose(_ids[i]))
	_list.item_activated.connect(func(i: int) -> void: selected.emit(_ids[i]))
	_list.resized.connect(_list.ensure_current_is_visible.call_deferred)
	left.add_child(_list)

func _detail(box: PanelContainer) -> void:
	_panel.add_theme_constant_override("separation", 7)
	box.add_child(_panel)
	_label(box, _empty, "No species fits this search.", 19, DIM)
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	_panel.add_child(row)
	_name.size_flags_horizontal = SIZE_EXPAND_FILL
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label(row, _name, "", 28, INK)
	_label(row, _type, "", 15, DIM)
	_latin.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_label(_panel, _latin, "", 16, DIM)
	# A soft light behind rotating forms keeps dark wings and bark visible.
	var light := GradientTexture2D.new()
	light.fill = GradientTexture2D.FILL_RADIAL
	light.fill_from = Vector2(0.5, 0.5)
	light.fill_to = Vector2(1, 0.5)
	light.gradient = Gradient.new()
	light.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	_glow.texture = light
	_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_glow.custom_minimum_size.y = 144
	_glow.size_flags_vertical = SIZE_EXPAND_FILL
	_panel.add_child(_glow)
	_glow.add_child(_portrait)
	_portrait.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_fact.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label(_panel, _fact, "", 17, INK)
	var facts := GridContainer.new()
	facts.columns = 2
	facts.add_theme_constant_override("h_separation", 16)
	facts.add_theme_constant_override("v_separation", 6)
	_panel.add_child(facts)
	for f: Array in [["Lives in", _where], ["Food", _food]]:
		_label(facts, Label.new(), f[0], 15, LEAF)
		f[1].size_flags_horizontal = SIZE_EXPAND_FILL
		f[1].autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_label(facts, f[1], "", 15, DIM)
	_button(_panel, _play, "Play as this species", LEAF)
	_play.pressed.connect(func() -> void:
		if _chosen != "": selected.emit(_chosen))

func _box(colour: Color, x: int, y: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.set_corner_radius_all(5)
	box.content_margin_left = x
	box.content_margin_right = x
	box.content_margin_top = y
	box.content_margin_bottom = y
	return box

func _button(parent: Container, b: Button, title: String, tint: Color) -> void:
	b.text = title
	b.custom_minimum_size.y = 48
	b.size_flags_vertical = SIZE_SHRINK_CENTER
	for state: String in ["normal", "hover", "pressed"]:
		var base := tint if tint == LEAF else Color("293b31")
		var bg := base.lightened(0.12) if state == "hover" else (base.darkened(0.15) if state == "pressed" else base)
		b.add_theme_stylebox_override(state, _box(bg, 19, 8))
	for state: String in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		b.add_theme_color_override(state, Color("15261a") if tint == LEAF else tint)
	parent.add_child(b)

func _label(parent: Container, label: Label, title: String, fs: int, tint: Color) -> void:
	label.text = title
	label.add_theme_font_size_override("font_size", fs)
	label.add_theme_color_override("font_color", tint)
	parent.add_child(label)

func typing() -> bool: return _search.has_focus()

func open(last_kind: String = "") -> void:
	_group = ""
	_search.text = ""
	if _index.is_empty():
		# A Korean name can be typed even when the interface is in English.
		var ko: Dictionary = Say._words if not Say._words.is_empty() else JSON.parse_string(FileAccess.get_file_as_string(Say.FILE))
		for k: Dictionary in _web.kinds.values():
			if not Run.playable(_web, k.id): continue
			var family: String = "Water microbes" if k.group == "rivermicrobes" else WebView.MANY.get(k.group, _web.species[k.group].name)
			_index[k.id] = " ".join([k.name, k.sci, ko.get(k.name, ""), family, ko.get(family, "")]).to_lower()
	_chosen = last_kind if _index.has(last_kind) else "panthera_onca"
	_order = _index.keys()
	_order.sort_custom(func(a: String, b: String) -> bool: return Say.t(_web.kinds[a].name) < Say.t(_web.kinds[b].name))
	_fill()

func _fill() -> void:
	var query := _search.text.strip_edges().to_lower()
	for g: String in _chips: _chips[g].set_pressed_no_signal(g == _group)
	_reset.disabled = query.is_empty() and _group == ""
	_list.clear()
	_ids.clear()
	for id: String in _order:
		var k: Dictionary = _web.kinds[id]
		var group: String = _web.species[k.group].group
		if _group != "" and _group != group: continue
		if query != "" and not _index[id].contains(query): continue
		_ids.append(id)
		var i := _list.add_item(k.name)
		_list.set_item_custom_fg_color(i, WebView.COLORS[group].lerp(INK, 0.4))
	_count.text = "%d species" % _ids.size()
	_choose(_chosen if _chosen in _ids else (_ids[0] if not _ids.is_empty() else ""))

func _choose(id: String) -> void:
	_chosen = id
	_empty.visible = id == ""
	_panel.visible = id != ""
	_play.disabled = id == ""
	if id == "": return
	_list.select(_ids.find(id))
	_list.ensure_current_is_visible()
	var k: Dictionary = _web.kinds[id]
	var s: Dictionary = _web.species[k.group]
	_name.text = k.name
	_type.text = CATEGORIES.get(s.group, WebView.NAMES[s.group])
	_glow.self_modulate = Color(WebView.COLORS[s.group].lerp(INK, 0.35), 0.34)
	_type.add_theme_color_override("font_color", WebView.COLORS[s.group].lerp(INK, 0.25))
	_latin.text = k.sci
	_fact.text = k.difference.trim_suffix(".") + "."
	var places: Array = [k.in] if k.has("in") else s.habitats
	_where.text = ", ".join(places.map(func(h: String) -> String: return Say.t(Guide.PLACES.get(h, h))))
	_food.text = _diet(k)
	if is_inside_tree(): _portrait.show_kind(id, _library)

func _diet(k: Dictionary) -> String:
	var links := _web.eats(k.group).filter(func(l: Dictionary) -> bool: return _web.takes(k.id, l))
	links.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.pref > b.pref)
	var foods := PackedStringArray()
	for link: Dictionary in links:
		var label := Say.t(WebView.MANY.get(link.food, _web.species[link.food].name))
		if label not in foods: foods.append(label)
		if foods.size() == 3: break
	return ", ".join(foods) if not foods.is_empty() else "Falls from the living forest"
