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
var _lit: Array = []             ## meshes that have a line now
var _green: Array = []           ## the materials of plants that have one
var _wait := 0.0

func _init(g: Game) -> void:
	game = g
	for m: ShaderMaterial in [_live, _dead, _tiny]: m.shader = preload("res://actors/outline.gdshader")
	_tiny.set_shader_parameter("small", 1.0)
	_dead.set_shader_parameter("line", Color("ffb45a"))

func step(dt: float) -> void:
	_wait -= dt
	if _wait > 0.0: return
	_wait = 0.2
	var p := game.player
	var show := on and game.alive
	var lit := []
	if show:
		for n: Wildlife.Actor in game.wildlife.actors:
			if n.pos.distance_to(p.pos) < FAR and p._can_eat(n): lit.append([n.body.mesh, _live])
		for c: Dictionary in game.wildlife.carcasses:
			if c.pos.distance_to(p.pos) < FAR and Wildlife.meat(c) and p._likes_dead(c): lit.append([c.body.mesh, _dead])
		if p.role == "frog": for m: Node in game.bugs.get_children(): if m is MultiMeshInstance3D: lit.append([m, _tiny])
		if p.role != "frog": for m: Node in game.smalls.get_children(): if m.visible and not game.web.link(p.role, m.get_meta("group")).is_empty(): lit.append([m, _tiny])
		if game.shoals.visible and not game.web.link(p.role, "smallfish").is_empty(): lit.append([game.shoals.get_child(0), _tiny])
	var now := lit.map(func(x: Array) -> Variant: return x[0])
	for m: Variant in _lit: if is_instance_valid(m) and m not in now: m.material_overlay = null
	for x: Array in lit: if x[0].material_overlay != x[1]: x[0].material_overlay = x[1]
	_lit = now
	_plants(show)

## Plants are thin: their line is drawn inside their own edge.
func _plants(show: bool) -> void:
	var now := []
	if show:
		for key: String in game.world._single:
			var all: Array = game.world._single[key]
			if all.is_empty() or not all[0].visible or not eats_plant(all[0].get_meta("species", "")): continue
			for m: MultiMeshInstance3D in all: if m.material_override not in now: now.append(m.material_override)
	for m: ShaderMaterial in _green: if m not in now: m.set_shader_parameter("wanted", 0.0)
	for m: ShaderMaterial in now: if m not in _green: m.set_shader_parameter("wanted", 1.0)
	_green = now

func eats_plant(id: String) -> bool:
	var k: Dictionary = game.web.kinds.get(id, {})
	return not k.is_empty() and not game.web.link(game.player.role, k.group).is_empty()
