class_name Outlines
extends RefCounted
## Draws a line round everything you can eat: living prey, dead bodies, small animals and plants.
## Only what you could see anyway gets a line; nothing shows through a trunk.

const FAR := 45.0
var on := true
var game: Game
var _live := ShaderMaterial.new()
var _dead := ShaderMaterial.new()
var _tiny := ShaderMaterial.new()
var _focused := ShaderMaterial.new()
var _ping := ShaderMaterial.new()
var _lit: Array = []             ## meshes that have a line now
var _green := {}           ## the materials of plants that have one
var _wait := 0.0

func _init(g: Game) -> void:
	game = g
	for m: ShaderMaterial in [_live, _dead, _tiny, _focused, _ping]: m.shader = preload("res://actors/outline.gdshader")
	_tiny.set_shader_parameter("small", 1.0)
	for m: ShaderMaterial in [_focused, _ping]:
		m.set_shader_parameter("line", Color("69efff"))
		m.set_shader_parameter("dots", 3.4)
	_ping.set_shader_parameter("small", 1.0)
	_ping.set_shader_parameter("floor_dots", 1.6)
	_dead.set_shader_parameter("line", Color("ffb45a"))

func step(dt: float, visitor: Variant = null) -> void:
	_wait -= dt
	if _wait > 0.0: return
	_wait = 0.2
	var p := game.player
	var show: bool = on and game.alive and p.visible and (visitor == null or not visitor.inside_nest)
	var lit := []
	if show:
		for n: Wildlife.Actor in game.wildlife.actors:
			if n.pos.distance_to(p.pos) >= FAR: continue
			var prey: bool = n.a.species in visitor.diet if visitor != null else p._can_eat(n)
			if prey: lit.append([n.body.mesh, _focused if visitor == null and p.detected.has(n.id) else _live])
		for c: Dictionary in game.wildlife.carcasses:
			if c.pos.distance_to(p.pos) >= FAR or not Wildlife.meat(c): continue
			var edible: bool = (c.species in visitor.diet or "carrion" in visitor.diet) if visitor != null else p._likes_dead(c)
			if edible: lit.append([c.body.mesh, _dead])
		if visitor != null or p.role == "frog" or _edible("ants"):
			for m: Node in game.bugs.get_children():
				if m is MultiMeshInstance3D and (visitor == null or m.get_meta("group","") in visitor.diet): lit.append([m, _tiny])
		if visitor != null or p.role != "frog":
			for m: Node in game.smalls.get_children():
				if not m.visible: continue
				var group: String = m.get_meta("group")
				if _edible(group, visitor): lit.append([m, _ping if visitor == null and p.scan > 0.0 and group in ["crabs", "prawns"] else _tiny])
		if game.shoals.visible and _edible("smallfish", visitor):
			var highlight := visitor == null and (p.scan > 0.0 or (p.role == "eel" and game.shoals.all.any(func(f: Dictionary) -> bool: return f.get("stun", 0.0) > 0.0)))
			lit.append([game.shoals.get_child(0), _ping if highlight else _tiny])
	var now := lit.map(func(x: Array) -> Variant: return x[0])
	for m: Variant in _lit: if is_instance_valid(m) and m not in now: m.material_overlay = null
	for x: Array in lit: if x[0].material_overlay != x[1]: x[0].material_overlay = x[1]
	_lit = now
	_plants(show, visitor)

## Plants are thin: their line is drawn inside their own edge.
func _plants(show: bool, visitor: Variant = null) -> void:
	var now := {}
	if show:
		var fruit := {}
		if visitor == null and game.player.sniff > 0.0:
			for item: Dictionary in game.player.fruit_trail(): fruit[item.kind] = true
		for key: String in game.world._single:
			var all: Array = game.world._single[key]
			if all.is_empty() or not all[0].visible: continue
			var id: String = all[0].get_meta("species", "")
			if not eats_plant(id, visitor): continue
			for m: MultiMeshInstance3D in all: now[m.material_override] = 2.0 if fruit.has(id) else 1.0
	for m: ShaderMaterial in _green: if not now.has(m): m.set_shader_parameter("wanted", 0.0)
	for m: ShaderMaterial in now: if _green.get(m, 0.0) != now[m]: m.set_shader_parameter("wanted", now[m])
	_green = now

func _edible(group: String, visitor: Variant = null) -> bool:
	if visitor != null: return group in visitor.diet
	var p := game.player
	var link := game.web.link(p.role, group)
	if link.is_empty() or not game.web.takes(p.r.kind, link): return false
	var eco := game.eco_of(p.id)
	return not eco.pools.has(group) or eco.biomass(group) > 0.05

func eats_plant(id: String, visitor: Variant = null) -> bool:
	var k: Dictionary = game.web.kinds.get(id, {})
	return not k.is_empty() and _edible(k.group, visitor)
