class_name WebView
extends Control
## The living food web. Height = steps away from plants. Lines run from food to eater, and the
## moving sparks are energy that really moved in this region during the last day.

const COLORS := {
	"plant": Color("7dbb63"), "dead": Color("9a8672"), "decomposer": Color("cbb489"), "invertebrate": Color("e3a94f"),
	"fish": Color("5aa7e0"), "amphibian": Color("3fd0b0"), "reptile": Color("b9cf3f"), "bird": Color("c79bf0"), "mammal": Color("f0805f"),
}
const NAMES := {"plant": "Plants", "dead": "Dead matter", "decomposer": "Fungi", "invertebrate": "Insects and other small life", "fish": "Fish",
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
const PANEL := 370.0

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

func setup(w: FoodWeb, e: Ecosystem, player_species: String) -> void:
	web = w
	eco = e
	you = player_species
	selected = player_species
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var f := SystemFont.new()
	f.font_names = ["Avenir Next", "Helvetica Neue", "Noto Sans", "DejaVu Sans"]
	_font = f
	_layout()

## Each species sits at the height of its food level; sideways it drifts toward what it is
## linked to, so land, canopy and river life gather by themselves.
func _layout() -> void:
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

func _at(id: String) -> Vector2:
	var area := Rect2(24, 92, size.x - PANEL - 60, size.y - 178)
	return area.position + _pos[id] * area.size

func _radius(id: String) -> float:
	return 4.0 + 9.0 * sqrt(clampf(eco.biomass(id), 0.0, 1.0))

func _process(delta: float) -> void:
	if visible:
		_time += delta
		queue_redraw()

## Real species of a group: those living here first, the most common on top.
func kinds_here(group: String) -> Array:
	var living := eco.living_kinds()
	var rows := []
	for k: Dictionary in web.kinds_of(group): rows.append([k, living.get(k.id, 0)])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1] if a[1] != b[1] else a[0].name < b[0].name)
	return rows

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN: _scroll += 60.0
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP: _scroll = maxf(0.0, _scroll - 60.0)
		for i in 2:
			if _tabs[i].has_point(event.position):
				show_kinds = i == 1
				_scroll = 0.0
				return
		if event.button_index != MOUSE_BUTTON_LEFT: return
	if event is InputEventMouse and event.position.x > size.x - PANEL - 18: return
	if event is InputEventMouse:
		_hover = ""
		var best := 26.0
		for id: String in _pos:
			var d: float = _at(id).distance_to(event.position)
			if d < best:
				best = d
				_hover = id
		if event is InputEventMouseButton and event.pressed and _hover != "":
			selected = _hover
			_scroll = 0.0

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.035, 0.055, 0.045, 0.94))
	_text(Vector2(28, 40), "The food web around you", 24, INK)
	_text(Vector2(28, 64), "Each line runs from food to the animal that eats it. Moving sparks show meals from the last day. Click one to follow it. Tab closes this.", 14, DIM)
	var focus := selected
	var near := {focus: true}
	var links := []
	for eater: String in web.species:
		for l: Dictionary in web.eats(eater):
			var on: bool = eater == focus or l.food == focus
			if on:
				near[eater] = true
				near[l.food] = true
			links.append([l.food, eater, on])
	for l: Array in links:
		if not l[2]: _link(l[0], l[1], false)
	for l: Array in links:
		if l[2]: _link(l[0], l[1], true)
	for id: String in _pos: _node(id, near.has(id))
	_legend()
	_panel(focus)

func _curve(food: String, eater: String) -> PackedVector2Array:
	var a := _at(food)
	var b := _at(eater)
	var mid := (a + b) * 0.5 + Vector2(b.y - a.y, a.x - b.x) * 0.12
	var pts := PackedVector2Array()
	for i in 17:
		var t := i / 16.0
		pts.append(a.lerp(mid, t).lerp(mid.lerp(b, t), t))
	return pts

func _link(food: String, eater: String, on: bool) -> void:
	if eco.biomass(food) <= 0.0 or eco.biomass(eater) <= 0.0:
		if not on: return
	var kg := eco.flow(eater, food)
	var c: Color = COLORS[web.species[food].group]
	var pts := _curve(food, eater)
	var w := 1.0
	if on: w = 1.4 + minf(4.5, log(1.0 + kg * 6.0) * 1.1)
	c.a = (0.85 if kg > 0.0 else 0.35) if on else (0.17 if kg > 0.0 else 0.06)
	draw_polyline(pts, c, w, true)
	if kg > 0.0:
		var n := 3 if on else 1
		for k in n:
			var t := fposmod(_time * (0.22 if on else 0.10) + float(k) / n + float(hash(food + eater) % 100) / 100.0, 1.0)
			var f := t * 16.0
			var i := mini(int(f), 15)
			var s := Color(1.0, 0.96, 0.78, 0.95 if on else 0.35)
			draw_circle(pts[i].lerp(pts[i + 1], f - i), 2.6 if on else 1.2, s)

func _node(id: String, on: bool) -> void:
	var s: Dictionary = web.species[id]
	var p := _at(id)
	var c: Color = COLORS[s.group]
	var alive := eco.biomass(id) > 0.0
	var a := 1.0 if on else 0.42
	var r := _radius(id)
	if id == you:
		draw_circle(p, r + 7.0 + sin(_time * 2.5) * 1.5, Color(1, 1, 1, 0.16))
		draw_arc(p, r + 5.0, 0, TAU, 40, Color.WHITE, 2.0, true)
	elif id == selected: draw_arc(p, r + 4.0, 0, TAU, 40, INK, 1.5, true)
	draw_circle(p, r + 1.5, Color(0.035, 0.055, 0.045))
	if alive: draw_circle(p, r, Color(c, a))
	else: draw_arc(p, 5.0, 0, TAU, 24, Color(c, a * 0.7), 1.2, true)
	var label := "You (%s)" % Roles.ALL[you].name if id == you else _short(id)
	var fs := 13 if on else 11
	var tw := _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var tp := p + Vector2(-tw * 0.5, r + fs + 2.0)
	draw_string_outline(_font, tp, label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0.035, 0.055, 0.045, 0.9))
	draw_string(_font, tp, label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(INK, 1.0 if on else (0.75 if id == _hover else 0.5)))

func _short(id: String) -> String:
	if MANY.has(id): return MANY[id]
	var n: String = web.species[id].name
	for cut: String in [" (jungle rabbit)", "White-throated ", "Yellow-spotted ", "Yellow-footed ", "White-plumed ", "Nine-banded ", "Red-rumped ", "Razor-billed ", "Fork-tailed ",
		"Brown-throated ", "South American ", " and seeds", " and shoots", " and caterpillars", " and springtails", " and larvae", " and katydids", " and algae", " and nectar",
		" and shrimp", " and scorpions", "Understory ", " and wood", "Red-bellied ", "Collared ", "Common ", "Royal ", " lizard", "Lowland ", "Dyeing ", "Mosquitoes and "]: n = n.replace(cut, "")
	return n.substr(0, 1).to_upper() + n.substr(1)

func _text(p: Vector2, t: String, fs: int, c: Color) -> void:
	draw_string(_font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)

func _para(p: Vector2, t: String, w: float, fs: int, c: Color) -> float:
	draw_multiline_string(_font, p, t, HORIZONTAL_ALIGNMENT_LEFT, w, fs, -1, c)
	return _font.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, w, fs).y

func _legend() -> void:
	var x := 28.0
	for g: String in NAMES:
		draw_circle(Vector2(x + 5, size.y - 28), 5, COLORS[g])
		_text(Vector2(x + 16, size.y - 23), NAMES[g], 13, DIM)
		x += 34 + _font.get_string_size(NAMES[g], HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x

func _panel(id: String) -> void:
	var s: Dictionary = web.species[id]
	var x := size.x - PANEL
	var w := PANEL - 36.0
	draw_rect(Rect2(x - 18, 0, PANEL + 18, size.y), Color(0.06, 0.09, 0.075, 0.96))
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
			var tw := _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			_tabs[i] = Rect2(tx - 8, y - 20, tw + 16, 30)
			var on := show_kinds == (i == 1)
			_text(Vector2(tx, y), label, 15, INK if on else DIM)
			if on: draw_rect(Rect2(tx, y + 7, tw, 2), COLORS[s.group])
			tx += tw + 28
		y += 36.0
		if show_kinds:
			_kinds(x, y, w, all, s.kind == "animal")
			return
	y = _list(x, y, w, "Eats", web.eats(id).map(func(l: Dictionary) -> Array: return [l.food, l.pref, l.note, eco.flow(id, l.food)]))
	_list(x, y, w, "Eaten by", web.eaten_by(id).map(func(l: Dictionary) -> Array: return [l.eater, l.pref, l.note, eco.flow(l.eater, id)]))

func _kinds(x: float, y: float, w: float, rows: Array, counted: bool) -> void:
	var top := y
	var tall := 0.0
	for r: Array in rows: tall += 28.0 + _font.get_multiline_string_size(r[0].difference, HORIZONTAL_ALIGNMENT_LEFT, w - 16, 12).y
	_scroll = clampf(_scroll, 0.0, maxf(0.0, tall - (size.y - top - 40.0)))
	y -= _scroll
	for r: Array in rows:
		var k: Dictionary = r[0]
		var h := 28.0 + _font.get_multiline_string_size(k.difference, HORIZONTAL_ALIGNMENT_LEFT, w - 16, 12).y
		if y > top - 6.0 and y + h < size.y - 14.0:
			var here: bool = r[1] > 0
			var c: Color = COLORS[web.species[k.group].group]
			if here: draw_circle(Vector2(x + 5, y - 5), 4, c)
			else: draw_arc(Vector2(x + 5, y - 5), 3.5, 0, TAU, 16, Color(c, 0.6), 1.0, true)
			_text(Vector2(x + 16, y), k.name, 14, INK if here else DIM)
			var n := "elsewhere" if not here else ("%d here" % r[1] if counted else "%d%%" % maxi(1, roundi(r[1] * 100.0)))
			_text(Vector2(x + w - _font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x, y), n, 12, DIM)
			draw_multiline_string(_font, Vector2(x + 16, y + 16), k.difference, HORIZONTAL_ALIGNMENT_LEFT, w - 16, 12, -1, DIM)
		y += h

func _list(x: float, y: float, w: float, title: String, rows: Array) -> float:
	_text(Vector2(x, y), title, 16, INK)
	y += 22.0
	if rows.is_empty():
		var nothing := "Sunlight, water and soil" if title == "Eats" and web.species[selected].kind == "producer" else ("Falls from the living forest" if title == "Eats" else "Nothing hunts it. Hunger, age and wounds do.")
		_text(Vector2(x, y), nothing, 14, DIM)
		return y + 28.0
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	var shown := 0
	for r: Array in rows:
		if shown >= 9 or y > size.y - 60.0:
			_text(Vector2(x + 16, y), "and %d more" % (rows.size() - shown), 13, DIM)
			y += 20.0
			break
		draw_circle(Vector2(x + 5, y - 5), 4, COLORS[web.species[r[0]].group])
		_text(Vector2(x + 16, y), _short(r[0]), 14, INK)
		draw_rect(Rect2(x + w - 74, y - 8, 74, 5), Color(1, 1, 1, 0.09))
		draw_rect(Rect2(x + w - 74, y - 8, 74 * r[1], 5), Color(COLORS[web.species[r[0]].group], 0.9))
		if r[2] != "":
			y += 16.0
			draw_string(_font, Vector2(x + 16, y), r[2], HORIZONTAL_ALIGNMENT_LEFT, w - 16, 12, DIM)
		y += 20.0
		shown += 1
	return y + 14.0
