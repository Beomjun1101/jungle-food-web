class_name WebView
extends Control
## The living food web. Height = steps away from plants. Lines run from food to eater, and the
## moving sparks are energy that really moved in this region during the last day.

const COLORS := {
	"plant": Color("7dbb63"), "dead": Color("9a8672"), "decomposer": Color("cbb489"), "invertebrate": Color("e3a94f"),
	"fish": Color("5aa7e0"), "amphibian": Color("3fd0b0"), "reptile": Color("b9cf3f"), "bird": Color("c79bf0"), "mammal": Color("f0805f"),
}
const NAMES := {"plant": "Plants", "dead": "Dead matter", "decomposer": "Fungi and bacteria", "invertebrate": "Insects and other small life", "fish": "Fish",
	"amphibian": "Amphibians", "reptile": "Reptiles", "bird": "Birds", "mammal": "Mammals"}
## A dot that holds many species is named for all of them.
const MANY := {"piranha": "Piranhas", "tambaqui": "Fruit-eating fish", "catfish": "Catfish", "arapaima": "Arapaima and arowana", "eel": "Electric and swamp eels", "stingray": "River stingrays",
	"frog": "Poison frogs", "treefrog": "Tree frogs", "toad": "Toads", "lizard": "Small lizards", "tegu": "Tegus", "iguana": "Iguanas", "tortoise": "Tortoises", "turtle": "River turtles",
	"groundsnake": "Ground snakes", "viper": "Pit vipers", "boa": "Boas", "caiman": "Small caimans", "hummingbird": "Hummingbirds", "antbird": "Small forest birds", "macaw": "Macaws and parrots",
	"toucan": "Toucans", "curassow": "Curassows and guans", "kingfisher": "Fishing birds", "owl": "Owls", "vulture": "Vultures", "harpy": "Eagles", "bat": "Forest bats", "vampire": "Vampire bats",
	"opossum": "Opossums", "rat": "Rats", "agouti": "Agoutis", "armadillo": "Armadillos", "anteater": "Anteaters", "sloth": "Sloths", "squirrelmonkey": "Small monkeys", "capuchin": "Capuchins and sakis",
	"howler": "Large monkeys", "coati": "Coati and kinkajou", "deer": "Brocket deer", "peccary": "Peccaries", "tayra": "Small carnivores", "margay": "Small cats", "otter": "Otters", "dolphin": "River dolphins"}
const INK := Color("eef3e6")
const DIM := Color("a9b8a2")
const FOOD := Color("a4dc6e")       ## lines to what the chosen one eats
const DANGER := Color("ff7a55")     ## lines to what eats it

var web: FoodWeb
var eco: Ecosystem
var you := "ocelot"
var selected := "ocelot"
var _pos: Dictionary = {}
var _time := 0.0
var _hover := ""
var _font: Font
var show_kinds := false          ## right panel: food links, or the real species in the group
var journal: Dictionary = {}
var _tabs := [Rect2(), Rect2()]
var _scroll := 0.0
var zoom := 1.0
var pan := Vector2.ZERO
var close_up := false            ## only the chosen one, its food and its hunters
var switched_off: Dictionary = {}      ## groups switched off in the legend
var query := ""
var _fit: Dictionary = {}        ## the same places, moved apart until no dots touch in this window
var _spread_for := Vector2.ZERO
var _legend_rows := 1
var _now: Dictionary = {}        ## where each dot is on its way to its place
var _seen_part: Dictionary = {}  ## how visible each dot is, 0..1
var _press := Vector2.INF
var _drag := false
var _rows: Array = []            ## [rect, id] in the side panel
var _marks: Array = []           ## [rect, group] in the legend
var _search := LineEdit.new()
var _bar := HBoxContainer.new()
var _close_button := Button.new()
var _hits: Array = []            ## [rect, group, words] found by the search

func setup(w: FoodWeb, e: Ecosystem, player_species: String) -> void:
	web = w
	eco = e
	you = player_species
	selected = player_species
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_font = load(Hud.FONT)
	_layout()
	_now = _pos.duplicate()
	_bar.add_theme_constant_override("separation", 6)
	add_child(_bar)
	_search.placeholder_text = "Search an animal or plant"
	_search.custom_minimum_size.x = 270
	_search.text_changed.connect(func(t: String) -> void: query = t.strip_edges().to_lower())
	_search.text_submitted.connect(func(_t: String) -> void:
		var all := find(query)
		if not all.is_empty(): choose(all[0][0]))
	_bar.add_child(_search)
	_tool(_close_button, "Close-up", func() -> void: set_close(not close_up))
	_tool(Button.new(), "My animal", func() -> void:
		choose(you)
		center_on(you))
	_tool(Button.new(), "Reset view", reset)

func _tool(b: Button, t: String, f: Callable) -> void:
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(f)
	_bar.add_child(b)

func set_close(on: bool) -> void:
	close_up = on
	_close_button.text = "Whole web" if on else "Close-up"
	zoom = 1.0
	pan = Vector2.ZERO

func reset() -> void:
	set_close(false)
	switched_off.clear()
	query = ""
	_search.text = ""
	selected = you
	_scroll = 0.0

func choose(id: String) -> void:
	selected = id
	_scroll = 0.0
	query = ""
	_search.text = ""
	_search.release_focus()

func center_on(id: String) -> void:
	if close_up: return
	zoom = maxf(zoom, 1.8)
	pan = Vector2.ZERO
	if _spread_for != _area().size: _spread()
	pan = _middle() - _at(id, _fit)

## Whether a name holds these words, in English or in the language on the screen.
static func _holds(name_: String, words: String) -> bool: return name_.to_lower().contains(words) or Say.t(name_).contains(words)

func typing() -> bool: return _search.has_focus()

## Groups whose own name, or the name of one of their species, holds these words: [group, words].
func find(words: String) -> Array:
	var out := []
	if words == "": return out
	for id: String in web.species:
		if _holds(MANY.get(id, web.species[id].name), words): out.append([id, MANY.get(id, web.species[id].name)])
	for k: Dictionary in web.kinds.values():
		if (_holds(k.name, words) or k.sci.to_lower().contains(words)) and not out.any(func(o: Array) -> bool: return o[1] == k.name): out.append([k.group, k.name])
	return out

## Everything tied to one group: {id: "food" / "hunter" / "both"}.
func ties(id: String) -> Dictionary:
	var out := {}
	for l: Dictionary in web.eats(id): out[l.food] = "food"
	for l: Dictionary in web.eaten_by(id): out[l.eater] = "both" if out.has(l.eater) else "hunter"
	out.erase(id)
	return out

## Places for the close-up: hunters above, the chosen one in the middle, food below.
func near_places(id: String) -> Dictionary:
	var out := {id: Vector2(0.5, 0.5)}
	var up := []
	var down := []
	var t := ties(id)
	for k: String in t: (down if t[k] == "food" else up).append(k)
	for side: Array in [[up, 0.36, -1.0], [down, 0.64, 1.0]]:
		var all: Array = side[0]
		all.sort_custom(func(a: String, b: String) -> bool: return web.trophic_level(a) < web.trophic_level(b) if web.trophic_level(a) != web.trophic_level(b) else a < b)
		var rows := maxi(1, ceili(all.size() / 6.0))
		var per := ceili(all.size() / float(rows))
		for i in all.size():
			var row := i / per
			var many := mini(per, all.size() - row * per)
			out[all[i]] = Vector2(0.5 + (i % per - (many - 1) * 0.5) * 0.158, side[1] + side[2] * row * (0.34 / maxf(1.0, rows - 1.0) if rows > 1 else 0.0) + side[2] * (0.14 if rows == 1 else 0.0) + (0.025 if i % 2 == 1 else 0.0))
	return out

## Each species sits at the height of its food level; sideways it drifts toward what it is
## linked to, so land, canopy and river life gather by themselves.
func _layout() -> void:
	var kept: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/web_layout.json")) if FileAccess.file_exists("res://data/web_layout.json") else null
	if kept is Dictionary and kept.size() == web.species.size() and web.species.keys().all(func(id: String) -> bool: return kept.has(id)):
		for id: String in kept: _pos[id] = Vector2(kept[id][0], kept[id][1])
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var home := {"water": 0.12, "flooded": 0.33, "forest": 0.55, "clearing": 0.72, "canopy": 0.9}
	var ids := web.species.keys()
	var top := 1.0
	for id: String in ids: top = maxf(top, web.trophic_level(id))
	for id: String in ids:
		var x := 0.0
		for h: String in web.species[id].habitats: x += home[h]
		x /= web.species[id].habitats.size()
		var level := web.trophic_level(id)
		var y := (level - 1.0) * 0.27 if level < 2.0 else 0.27 + (level - 2.0) / (top - 2.0) * 0.73
		if level == 2.0: y += rng.randf_range(-0.07, 0.07)  # plant eaters fill a band, not a line
		_pos[id] = Vector2(x + rng.randf_range(-0.04, 0.04), 1.0 - y)
	var anchor := _pos.duplicate()
	var need := Vector2(0.094, 0.056)  # room for a dot and its name
	for step in 900:
		for i in ids.size():
			var a: String = ids[i]
			for j in range(i + 1, ids.size()):
				var b: String = ids[j]
				var d: Vector2 = _pos[a] - _pos[b]
				var ox := need.x - absf(d.x)
				var oy := need.y - absf(d.y)
				if ox > 0.0 and oy > 0.0:
					var push := Vector2(signf(d.x) * ox * 0.22, 0) if ox * 0.35 < oy else Vector2(0, signf(d.y) * oy * 0.22)
					if push == Vector2.ZERO: push = Vector2(0.004, 0)
					_pos[a] += push
					_pos[b] -= push
			_pos[a] = _pos[a].lerp(anchor[a], 0.006)
			_pos[a] = _pos[a].clamp(Vector2(0.045, 0.0), Vector2(0.955, 1.0 if anchor[a].y > 0.99 else 0.9))
			if anchor[a].y > 0.99: _pos[a].y = 1.0

## The panel on the right leaves the web its room in a narrow window.
func side_w() -> float: return clampf(size.x * 0.27, 270.0, 370.0)
func _roomy() -> float: return clampf(_area().size.x / 900.0, 0.72, 1.0)
func _area() -> Rect2: return Rect2(24, 128, size.x - side_w() - 60, size.y - 232 - (_legend_rows - 1) * 22.0)
func _middle() -> Vector2: return _area().get_center()

func _at(id: String, places := _now) -> Vector2:
	var area := _area()
	return (area.position + places[id] * area.size - _middle()) * zoom + _middle() + pan

## In a small window the dots of the whole web would lie on each other. They move apart, more to the
## side than up or down, because the height says how far from the plants an animal eats.
func _spread() -> void:
	_spread_for = _area().size
	_fit = _pos.duplicate()
	var room := _spread_for
	if room.x < 50.0 or room.y < 50.0: return
	var ids := _pos.keys()
	var at := PackedVector2Array()
	for id: String in ids: at.append(_pos[id] * room)
	var need := 40.0 * _roomy()
	for step in 60:
		var moved := false
		for i in ids.size(): for j in range(i + 1, ids.size()):
			var d := at[i] - at[j]
			if absf(d.x) >= need or absf(d.y) >= need or d.length() >= need: continue
			var push := (Vector2(d.x if absf(d.x) > 1.0 else (1.0 if (i + j) % 2 else -1.0), d.y * 0.5)).normalized() * (need - d.length()) * 0.5
			if _pos[ids[i]].y > 0.99: push.y = 0.0
			at[i] = (at[i] + push).clamp(Vector2(need * 0.5, 0), room - Vector2(need * 0.5, 0))
			at[j] = (at[j] - push).clamp(Vector2(need * 0.5, 0), room - Vector2(need * 0.5, 0))
			moved = true
		if not moved: break
	for i in ids.size(): _fit[ids[i]] = Vector2(at[i].x / room.x, 1.0 if _pos[ids[i]].y > 0.99 else at[i].y / room.y)

func _radius(id: String) -> float:
	return _roomy() * (4.0 + 9.0 * sqrt(clampf(eco.biomass(id), 0.0, 1.0))) * (1.35 if close_up else lerpf(1.0, 1.35, clampf((zoom - 1.0) / 2.0, 0.0, 1.0)))

func _process(delta: float) -> void:
	if not visible: return
	_time += delta
	_bar.position = Vector2(28, 78 - 4)
	if _spread_for != _area().size: _spread()
	var goal := near_places(selected) if close_up else _fit
	for id: String in _pos:
		var there: bool = goal.has(id) and not (switched_off.has(web.species[id].group) and id != selected)
		_seen_part[id] = move_toward(_seen_part.get(id, 1.0), 1.0 if there else 0.0, delta * 5.0)
		if goal.has(id): _now[id] = _now[id].lerp(goal[id], minf(1.0, delta * 9.0))
	queue_redraw()

## Real species of a group: those living here first, the most common on top.
func kinds_here(group: String) -> Array:
	var living := eco.living_kinds()
	var rows := []
	for k: Dictionary in web.kinds_of(group): rows.append([k, living.get(k.id, 0)])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1] if a[1] != b[1] else a[0].name < b[0].name)
	return rows

func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouse: return
	var side: bool = event.position.x > size.x - side_w() - 18
	if event is InputEventMouseButton:
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
			var up: bool = event.button_index == MOUSE_BUTTON_WHEEL_UP
			if side: _scroll = maxf(0.0, _scroll + (-60.0 if up else 60.0))
			else: zoom_at(event.position, 1.15 if up else 1.0 / 1.15)
			return
		if event.pressed:
			_search.release_focus()
			for h: Array in _hits:
				if h[0].has_point(event.position):
					choose(h[1])
					if not close_up: center_on(h[1])
					return
			if side:
				_click_side(event.position)
				return
			for m: Array in _marks:
				if m[0].has_point(event.position):
					if switched_off.has(m[1]): switched_off.erase(m[1])
					else: switched_off[m[1]] = true
					return
			_press = event.position
			_drag = false
		elif _press != Vector2.INF:
			_press = Vector2.INF
			if not _drag and event.button_index == MOUSE_BUTTON_LEFT and _hover != "": choose(_hover)
			_drag = false
		return
	if _press != Vector2.INF:
		if _drag or event.position.distance_to(_press) > 5.0:
			_drag = true
			pan += event.relative
			_keep()
		return
	_hover = ""
	if side: return
	var best := 26.0
	for id: String in _pos:
		if _seen_part.get(id, 1.0) < 0.5: continue
		var d: float = _at(id).distance_to(event.position)
		if d < best:
			best = d
			_hover = id

func _click_side(at: Vector2) -> void:
	for i in 2:
		if _tabs[i].has_point(at):
			show_kinds = i == 1
			_scroll = 0.0
			return
	for r: Array in _rows:
		if r[0].has_point(at):
			choose(r[1])
			return

## The place under the pointer stays under the pointer.
func zoom_at(p: Vector2, by: float) -> void:
	var was := zoom
	zoom = clampf(zoom * by, 1.0, 5.0)
	pan = (pan + _middle() - p) * (zoom / was) + p - _middle()
	_keep()

## You cannot lose the web out of the window.
func _keep() -> void:
	var far := _area().size * 0.5 * zoom
	pan = pan.clamp(-far, far)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.035, 0.055, 0.045, 0.96))
	var focus := selected
	var tied := ties(focus)
	var links := []
	for eater: String in web.species:
		for l: Dictionary in web.eats(eater):
			if minf(_seen_part.get(eater, 1.0), _seen_part.get(l.food, 1.0)) < 0.3: continue
			links.append([l.food, eater, 1 if eater == focus else (2 if l.food == focus else 0)])
	for l: Array in links: if l[2] == 0 and not close_up: _link(l[0], l[1], 0)
	for l: Array in links: if l[2] > 0: _link(l[0], l[1], l[2])
	for id: String in _pos: _node(id, id == focus or tied.has(id))
	_names(focus, tied)
	draw_rect(Rect2(0, 0, size.x - side_w() - 18, 112), Color(0.035, 0.055, 0.045, 0.92))
	draw_rect(Rect2(0, size.y - 66 - (_legend_rows - 1) * 22.0, size.x - side_w() - 18, 66 + (_legend_rows - 1) * 22.0), Color(0.035, 0.055, 0.045, 0.92))
	_text(Vector2(28, 38), "The food web around you", 24, INK)
	var help := Say.t("Lines run from food to the animal that eats it. Sparks are real meals of the last day. Wheel: zoom. Drag: move. Tab: close.")
	var fits := size.x - side_w() - 56.0
	var fs_ := 13
	while fs_ > 10 and _font.get_string_size(help, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_).x > fits: fs_ -= 1
	# still too long: the sentences that fit, the keys first
	var parts := help.split(". ")
	while parts.size() > 1 and _font.get_string_size(". ".join(parts), HORIZONTAL_ALIGNMENT_LEFT, -1, fs_).x > fits: parts.remove_at(1 if parts.size() > 4 else 0)
	draw_string(_font, Vector2(28, 60), ". ".join(parts), HORIZONTAL_ALIGNMENT_LEFT, -1, fs_, DIM)
	_legend()
	_panel(focus)
	_found()
	if _hover != "" and not _drag: _tip(_hover)

func _curve(food: String, eater: String) -> PackedVector2Array:
	var a := _at(food)
	var b := _at(eater)
	var mid := (a + b) * 0.5 + Vector2(b.y - a.y, a.x - b.x) * 0.12
	var pts := PackedVector2Array()
	for i in 17:
		var t := i / 16.0
		pts.append(a.lerp(mid, t).lerp(mid.lerp(b, t), t))
	return pts

## tie: 0 none of the chosen one's, 1 its food, 2 its hunter.
func _link(food: String, eater: String, tie: int) -> void:
	if tie == 0 and (eco.biomass(food) <= 0.0 or eco.biomass(eater) <= 0.0): return
	var kg := eco.flow(eater, food)
	var c: Color = [COLORS[web.species[food].group], FOOD, DANGER][tie]
	var pts := _curve(food, eater)
	if tie == 0:
		c.a = (0.13 if kg > 0.0 else 0.04)
		draw_polyline(pts, c, 1.0)
		return
	c.a = 0.9 if kg > 0.0 else 0.45
	draw_polyline(pts, c, 1.4 + minf(3.5, log(1.0 + kg * 6.0) * 0.9), true)
	# the arrow shows who eats
	var tip := pts[16]
	var way := (pts[16] - pts[14]).normalized()
	tip -= way * (_radius(eater) + 5.0)
	draw_colored_polygon(PackedVector2Array([tip, tip - way * 11.0 + way.orthogonal() * 5.0, tip - way * 11.0 - way.orthogonal() * 5.0]), Color(c, 1.0))
	if kg > 0.0:
		for k in 3:
			var f := fposmod(_time * 0.22 + k / 3.0 + float(hash(food + eater) % 100) / 100.0, 1.0) * 16.0
			var i := mini(int(f), 15)
			draw_circle(pts[i].lerp(pts[i + 1], f - i), 2.6, Color(1.0, 0.96, 0.78, 0.95))

## How many species of a group you have met: [met, all].
func met(id: String) -> Array:
	var n := 0
	var all := web.kinds_of(id)
	for k: Dictionary in all: if journal.has(k.id): n += 1
	return [n, all.size()]

func _node(id: String, on: bool) -> void:
	var part: float = _seen_part.get(id, 1.0)
	if part <= 0.02: return
	var p := _at(id)
	var c: Color = COLORS[web.species[id].group]
	var a := (1.0 if on or id == _hover else 0.38) * part
	if query != "": a = part * (1.0 if _match(id) else 0.15)
	var r := _radius(id)
	if id == you:
		draw_circle(p, r + 7.0 + sin(_time * 2.5) * 1.5, Color(1, 1, 1, 0.16))
		draw_arc(p, r + 6.0, 0, TAU, 40, Color.WHITE, 2.0, true)
	if id == selected: draw_arc(p, r + 9.0, 0, TAU, 40, Color("ffe08a"), 2.0, true)
	draw_circle(p, r + 1.5, Color(0.035, 0.055, 0.045, part))
	if eco.biomass(id) > 0.0: draw_circle(p, r, Color(c, a))
	else: draw_arc(p, 5.0, 0, TAU, 24, Color(c, a * 0.7), 1.2, true)
	var m := met(id)
	if m[0] > 0: draw_arc(p, r + 3.0, -PI * 0.5, -PI * 0.5 + TAU * m[0] / maxf(1.0, m[1]), 32, Color(1, 1, 1, 0.75 * a), 1.6, true)

func _match(id: String) -> bool:
	if _holds(MANY.get(id, web.species[id].name), query): return true
	return web.kinds_of(id).any(func(k: Dictionary) -> bool: return _holds(k.name, query) or k.sci.to_lower().contains(query))

## Names never lie on top of each other: the ones that matter most are written first, and the
## others appear when you zoom in.
func _names(focus: String, tied: Dictionary) -> void:
	var order := _pos.keys()
	var weight := {}
	for id: String in order: weight[id] = (100.0 if id == you else 0.0) + (90.0 if id in [focus, _hover] else 0.0) + (50.0 if tied.has(id) else 0.0) + (60.0 if query != "" and _match(id) else 0.0) + web.trophic_level(id)
	order.sort_custom(func(a: String, b: String) -> bool: return weight[a] > weight[b])
	var taken: Array[Rect2] = [Rect2(0, 0, size.x - side_w() - 18, 112), Rect2(0, size.y - 66 - (_legend_rows - 1) * 22.0, size.x, 200)]
	var dots := {}
	for id: String in order:
		if _seen_part.get(id, 1.0) < 0.5: continue
		var d := _radius(id)
		dots[id] = Rect2(_at(id) - Vector2(d, d), Vector2(d, d) * 2.0)
	names_shown = 0
	for id: String in order:
		if _seen_part.get(id, 1.0) < 0.5: continue
		var on: bool = id in [you, focus, _hover] or tied.has(id)
		var label := "You (%s)" % Roles.ALL[you].name if id == you else _short(id)
		label = Say.t(label)
		var fs := 13 if on else 11
		var w := _font.get_string_size(Say.t(label), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var p := _at(id)
		var r := _radius(id) + (9.0 if id == focus else (5.0 if id == you else 0.0))
		var edge := size.x - side_w() - 22.0
		for off: Vector2 in [Vector2(-w * 0.5, r + fs + 3.0), Vector2(-w * 0.5, -r - 7.0), Vector2(r + 7.0, fs * 0.36), Vector2(-r - 7.0 - w, fs * 0.36)]:
			var q := p + off
			if off.x == -w * 0.5 and w < edge - 12.0: q.x = clampf(q.x, 6.0, edge - w)
			var box := Rect2(q.x - 2, q.y - fs, w + 4, fs + 4)
			if box.position.x < 2.0 or box.end.x > edge + 4.0 or taken.any(func(o: Rect2) -> bool: return o.intersects(box)): continue
			if id not in [you, focus, _hover] and dots.keys().any(func(o: String) -> bool: return o != id and (not on or tied.has(o) or o == you) and dots[o].intersects(box)): continue
			taken.append(box)
			names_shown += 1
			draw_string_outline(_font, q, label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0.035, 0.055, 0.045, 0.9))
			var a := 1.0 if on else 0.55
			if query != "" and not _match(id): a = 0.2
			draw_string(_font, q, label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(FOOD.lerp(INK, 0.6) if tied.get(id, "") == "food" else (DANGER.lerp(INK, 0.55) if tied.has(id) else INK), a))
			break

var names_shown := 0

func _tip(id: String) -> void:
	var lines := [MANY.get(id, web.species[id].name)]
	if web.species[id].kind == "animal": lines.append("%d living in this area" % eco.population(id) if eco.population(id) > 0 else "None in this area now")
	else: lines.append("%d%% of what this area can hold" % roundi(eco.biomass(id) * 100.0))
	var m := met(id)
	lines.append("You have met %d of its %d species" % m)
	if id != you:
		if not web.link(you, id).is_empty(): lines.append("You can eat it")
		if not web.link(id, you).is_empty(): lines.append("It hunts you")
	var w := 0.0
	for t: String in lines: w = maxf(w, _font.get_string_size(Say.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x)
	var at := _at(id) + Vector2(18, 18)
	at.x = minf(at.x, size.x - side_w() - 40 - w)
	at.y = minf(at.y, size.y - 90 - lines.size() * 18)
	draw_rect(Rect2(at, Vector2(w + 20, lines.size() * 18 + 12)), Color(0.02, 0.03, 0.025, 0.95))
	draw_rect(Rect2(at, Vector2(3, lines.size() * 18 + 12)), COLORS[web.species[id].group])
	for i in lines.size(): _text(at + Vector2(11, 20 + i * 18), lines[i], 13, INK if i == 0 else (DANGER if lines[i] == "It hunts you" else (FOOD if lines[i] == "You can eat it" else DIM)))

## What the search found, under the search field.
func _found() -> void:
	_hits.clear()
	if query == "": return
	var all := find(query)
	var x := 28.0
	var y := _bar.position.y + 38.0
	if all.is_empty():
		draw_rect(Rect2(x, y, 260, 28), Color(0.02, 0.03, 0.025, 0.97))
		_text(Vector2(x + 10, y + 19), "Nothing has this name", 13, DIM)
		return
	for i in mini(9, all.size()):
		var box := Rect2(x, y + i * 26, 330, 26)
		draw_rect(box, Color(0.09, 0.13, 0.11, 0.98) if box.has_point(get_local_mouse_position()) else Color(0.02, 0.03, 0.025, 0.97))
		draw_circle(box.position + Vector2(14, 13), 4, COLORS[web.species[all[i][0]].group])
		_text(box.position + Vector2(26, 18), all[i][1], 13, INK)
		_hits.append([box, all[i][0], all[i][1]])

func _short(id: String) -> String:
	if Say.korean(): return Say.t(MANY.get(id, web.species[id].name))
	if MANY.has(id): return MANY[id]
	var n: String = web.species[id].name
	for cut: String in [" (jungle rabbit)", "White-throated ", "Yellow-spotted ", "Yellow-footed ", "White-plumed ", "Nine-banded ", "Red-rumped ", "Razor-billed ", "Fork-tailed ",
		"Brown-throated ", "South American ", " and seeds", " and shoots", " and caterpillars", " and springtails", " and larvae", " and katydids", " and algae", " and nectar",
		" and shrimp", " and scorpions", "Understory ", " and wood", "Red-bellied ", "Collared ", "Common ", "Royal ", " lizard", "Lowland ", "Dyeing ", "Mosquitoes and "]: n = n.replace(cut, "")
	return n.substr(0, 1).to_upper() + n.substr(1)

func _text(p: Vector2, t: String, fs: int, c: Color) -> void:
	draw_string(_font, p, Say.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)

func _para(p: Vector2, t: String, w: float, fs: int, c: Color) -> float:
	t = Say.t(t)
	draw_multiline_string(_font, p, t, HORIZONTAL_ALIGNMENT_LEFT, w, fs, -1, c)
	return _font.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, w, fs).y

func _legend(paint := true) -> void:
	_marks.clear()
	var edge := size.x - side_w() - 30.0
	# two passes: count the rows, then draw them, so nothing is ever cut off
	var spots := []
	var x := 28.0
	var row := 0
	for g: String in NAMES:
		var w := _font.get_string_size(Say.t(NAMES[g]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		if x > 28.0 and x + w + 18 > edge:
			x = 28.0
			row += 1
		spots.append([g, x, row, w])
		x += 26 + w
	var tops := row + 1
	x = 28.0
	row = 0
	var keys := []
	for l: Array in [[FOOD, "what it eats"], [DANGER, "what eats it"], [Color.WHITE, "white ring: species you have met"], [Color("8b9a86"), "empty: not living here now"]]:
		var w := _font.get_string_size(Say.t(l[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		if x > 28.0 and x + 24 + w > edge:
			x = 28.0
			row += 1
		keys.append([l, x, row])
		x += 46 + w
	_legend_rows = tops + row
	var high := size.y - 16.0 - row * 22.0
	for m: Array in spots:
		var g: String = m[0]
		var at := Vector2(m[1], high - 24.0 - (tops - 1 - m[2]) * 22.0)
		_marks.append([Rect2(at.x - 4, at.y - 11, m[3] + 24, 22), g])
		if not paint: continue
		var off := switched_off.has(g)
		if off: draw_arc(at + Vector2(5, 0), 4.5, 0, TAU, 20, COLORS[g], 1.2, true)
		else: draw_circle(at + Vector2(5, 0), 5, COLORS[g])
		_text(at + Vector2(14, 5), NAMES[g], 12, Color(DIM, 0.45 if off else 1.0))
	if not paint: return
	for k: Array in keys:
		var at := Vector2(k[1], high + k[2] * 22.0)
		draw_line(at, at + Vector2(18, 0), k[0][0], 2.0)
		_text(at + Vector2(24, 5), k[0][1], 12, DIM)
	if x + _font.get_string_size(Say.t("Click a colour to hide or show it"), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x < edge: _text(Vector2(x, size.y - 11), "Click a colour to hide or show it", 12, Color(DIM, 0.7))

func _panel(id: String) -> void:
	var s: Dictionary = web.species[id]
	var x := size.x - side_w()
	var w := side_w() - 36.0
	draw_rect(Rect2(x - 18, 0, side_w() + 18, size.y), Color(0.06, 0.09, 0.075, 0.96))
	var y := 48.0
	y += _para(Vector2(x, y), MANY.get(id, s.name), w, 22, INK) - 4.0
	_text(Vector2(x, y), s.sci if not MANY.has(id) else "%d real species" % web.kinds_of(id).size(), 14, Color(COLORS[s.group], 0.95))
	y += 28.0
	var here := "Not found in this area"
	if s.kind == "animal":
		if eco.population(id) > 0: here = "%d living in this area" % eco.population(id)
	elif eco.biomass(id) > 0.0: here = "%d%% of what this area can hold" % roundi(eco.biomass(id) * 100.0)
	_text(Vector2(x, y), here, 15, INK)
	y += 24.0
	y += _para(Vector2(x, y), s.fact if not MANY.has(id) else "%s: %s" % [s.name, s.fact], w, 14, DIM) + 16.0
	var all := kinds_here(id)
	if not all.is_empty():
		var tx := x
		for i in 2:
			var label: String = ["Food links", "%d species" % all.size()][i]
			var tw := _font.get_string_size(Say.t(label), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			_tabs[i] = Rect2(tx - 8, y - 20, tw + 16, 30)
			var on := show_kinds == (i == 1)
			_text(Vector2(tx, y), label, 15, INK if on else DIM)
			if on: draw_rect(Rect2(tx, y + 7, tw, 2), COLORS[s.group])
			tx += tw + 28
		y += 36.0
		if show_kinds:
			_kinds(x, y, w, all, s.kind == "animal")
			return
	_rows.clear()
	var top := y - 18.0
	_scroll = clampf(_scroll, 0.0, maxf(0.0, _tall - (size.y - top - 20.0)))
	var from := y
	y -= _scroll
	y = _list(x, y, w, top, "Eats", web.eats(id).map(func(l: Dictionary) -> Array: return [l.food, web.usual(id, l), l.note, eco.flow(id, l.food)]))
	y = _list(x, y, w, top, "Eaten by", web.eaten_by(id).map(func(l: Dictionary) -> Array: return [l.eater, l.pref, l.note, eco.flow(l.eater, id)]))
	_tall = y + _scroll - from
	if _tall > size.y - top - 20.0 and _scroll < _tall - (size.y - top - 20.0) - 4.0:
		draw_rect(Rect2(x - 18, size.y - 26, side_w() + 18, 26), Color(0.06, 0.09, 0.075, 0.96))
		_text(Vector2(x, size.y - 9), "Scroll for more", 12, DIM)

var _tall := 0.0

func _kinds(x: float, y: float, w: float, rows: Array, counted: bool) -> void:
	var top := y
	var tall := 0.0
	for r: Array in rows: tall += 28.0 + _font.get_multiline_string_size(Say.t(r[0].difference), HORIZONTAL_ALIGNMENT_LEFT, w - 16, 12).y
	_scroll = clampf(_scroll, 0.0, maxf(0.0, tall - (size.y - top - 40.0)))
	y -= _scroll
	for r: Array in rows:
		var k: Dictionary = r[0]
		var h := 28.0 + _font.get_multiline_string_size(Say.t(k.difference), HORIZONTAL_ALIGNMENT_LEFT, w - 16, 12).y
		if y > top - 6.0 and y + h < size.y - 14.0:
			var here: bool = r[1] > 0
			var c: Color = COLORS[web.species[k.group].group]
			if here: draw_circle(Vector2(x + 5, y - 5), 4, c)
			else: draw_arc(Vector2(x + 5, y - 5), 3.5, 0, TAU, 16, Color(c, 0.6), 1.0, true)
			_text(Vector2(x + 16, y), k.name, 14, INK if here else DIM)
			var n := "elsewhere" if not here else ("%d here" % r[1] if counted else "%d%%" % maxi(1, roundi(r[1] * 100.0)))
			_text(Vector2(x + w - _font.get_string_size(Say.t(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x, y), n, 12, DIM)
			draw_multiline_string(_font, Vector2(x + 16, y + 16), Say.t(k.difference), HORIZONTAL_ALIGNMENT_LEFT, w - 16, 12, -1, DIM)
		y += h

func _list(x: float, y: float, w: float, top: float, title: String, rows: Array) -> float:
	var show := func(at: float) -> bool: return at > top + 12.0 and at < size.y - 6.0
	if show.call(y): _text(Vector2(x, y), title, 16, FOOD if title == "Eats" else DANGER)
	y += 22.0
	if rows.is_empty():
		var nothing := "Sunlight, water and soil" if title == "Eats" and web.species[selected].kind == "producer" else ("Falls from the living forest" if title == "Eats" else "Nothing hunts it. Hunger, age and wounds do.")
		if show.call(y): _text(Vector2(x, y), nothing, 14, DIM)
		return y + 28.0
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	for r: Array in rows:
		if show.call(y):
			draw_circle(Vector2(x + 5, y - 5), 4, COLORS[web.species[r[0]].group])
			_text(Vector2(x + 16, y), _short(r[0]), 14, INK)
			draw_rect(Rect2(x + w - 74, y - 8, 74, 5), Color(1, 1, 1, 0.09))
			draw_rect(Rect2(x + w - 74, y - 8, 74 * r[1], 5), Color(COLORS[web.species[r[0]].group], 0.9))
			_rows.append([Rect2(x - 6, y - 16, w + 12, 22), r[0]])
		if r[2] != "":
			y += 16.0
			if show.call(y): draw_string(_font, Vector2(x + 16, y), Say.t(r[2]), HORIZONTAL_ALIGNMENT_LEFT, w - 16, 12, DIM)
		y += 20.0
	return y + 14.0
