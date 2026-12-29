extends RefCounted
## What helps you to see: the small map, lines round food, and your own body in front of you.
var g: Game
var _tree: SceneTree

func run(t) -> void:
	_tree = t
	_lines(t)
	_own(t)
	_map(t)
	_words(t)
	g.free()

func _start(role: String) -> void:
	if g == null:
		g = Game.new()
		_tree.root.add_child(g)
		g.set_process(false)
		g.headless_setup(7)
	g.progress = g.practise(role)
	g.begin()
	g.wildlife.leave_all()
	g.step(0.02)

func _lines(t) -> void:
	_start("ocelot")
	var made := {}
	for sp: String in ["rat", "jaguar"]:
		var a := g.eco().add_animal(sp)
		g.eco().hold(a.id)
		var n := Wildlife.Actor.new()
		g.wildlife.enter(n, g.eco(), a, g.player.pos + Vector3(3, 0, 0), Wildlife.Life.GROUND)
		made[sp] = n
	var o := Outlines.new(g)
	o.step(1.0)
	t.check(made.rat.body.mesh.material_overlay != null, "prey has a line round it")
	var map := Minimap.new()
	_tree.root.add_child(map)
	map.setup(g)
	made.rat.pos = g.player.pos + g.player.fwd() * 0.8
	map._look_round()
	t.check(map.sees(made.rat) and not map._marks.any(func(dot: Array) -> bool: return dot[0] == made.rat.pos), "edible prey has no minimap dot")
	map.free()
	t.check(made.jaguar.body.mesh.material_overlay == null, "a jaguar is no food for an ocelot")
	o.on = false
	o.step(1.0)
	t.check(made.rat.body.mesh.material_overlay == null, "and the lines can be switched off")
	_start("tapeti")
	o = Outlines.new(g)
	t.check(o.eats_plant("paspalum_repens") == not g.web.link("tapeti", g.web.kinds.paspalum_repens.group).is_empty() and not o.eats_plant("nothing"), "plants follow the food web")
	o.on = true
	o.step(1.0)
	var lit := o._green.size()
	o.on = false
	o.step(1.0)
	t.check(lit > 0 and o._green.is_empty(), "a rabbit sees which plants it can eat (%d kinds)" % lit)

func _own(t) -> void:
	_start("piranha")
	var f := g.player.face
	f.pose(0.0, 0.0)
	t.check(not f.visible, "a fish at rest sees nothing of its own snout")
	f.pose(1.0, 1.0)
	t.check(f.visible, "its jaws show when it bites")
	for role: String in ["frog", "tapeti", "ocelot", "caiman", "jaguar"]:
		_start(role)
		var b := g.player.body
		var a := b.mesh.mesh.surface_get_arrays(0)
		var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var per := bones.size() / (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var other := 0
		for i: int in a[Mesh.ARRAY_INDEX]:
			var arm := 0.0
			for k in per:
				var bind := bones[i * per + k]
				if bind >= b.mesh.skin.get_bind_count(): continue
				var at := b.mesh.skin.get_bind_bone(bind)
				var n := b.skeleton.get_bone_name(at) if at >= 0 else String(b.mesh.skin.get_bind_name(bind))
				if n.begins_with("fr") or n.begins_with("fl"): arm += weights[i * per + k]
			if arm < 0.5: other += 1
		t.check(other == 0, "%s: looking down you see your forelegs and no shreds of the rest (%d corners)" % [role, other])

func _map(t) -> void:
	_start("tapeti")
	var m := Minimap.new()
	_tree.root.add_child(m)
	m.setup(g)
	for i in 40: m.step(0.05)
	t.check(m._from == Minimap.N * Minimap.N, "the map is painted after two seconds")
	g.player.yaw = 0.0
	t.check(m.at(g.player.pos + Vector3(0, 0, -5)).y < -1.0, "what is before you is at the top of the map")
	g.player.yaw = PI / 2
	t.check(m.at(g.player.pos + Vector3(-5, 0, 0)).y < -1.0, "also when you turn")
	t.check(Minimap.colour(-1.0, 0.0, 1.0).b > Minimap.colour(1.0, 0.0, 1.0).b, "water is blue")
	# a hunter behind you is not betrayed
	var a := g.eco().add_animal("ocelot")
	g.eco().hold(a.id)
	var n := Wildlife.Actor.new()
	g.wildlife.enter(n, g.eco(), a, g.player.pos - g.player.fwd() * 9.0, Wildlife.Life.GROUND)
	t.check(not m.sees(n), "the map does not show a hunter behind your back")
	m.free()

func _words(t) -> void:
	var guide := Guide.new()
	_tree.root.add_child(guide)
	guide.setup(g.web, g.world.library)
	guide.open({"morpho_menelaus": {"seen": 1, "eaten": 1}})
	var was := guide.chosen
	guide.query = "zzzz"
	guide._fill()
	t.check(guide.chosen == "" and guide._to_web.disabled and not guide._portrait.visible and g.web.kinds[was].name not in guide._page.text, "a search without a result shows no old species")
	guide.query = ""
	guide.only = "met"
	guide._fill()
	t.check(guide.chosen == was and not guide._to_web.disabled, "and the page comes back with the list")
	guide.group = "amphibian"
	guide._fill()
	t.check(guide.chosen == "" , "no amphibian met: no other animal is shown")
	guide.group = ""
	guide.only = "all"
	var portrait := guide._portrait
	guide.open({"axonopus_compressus": {"seen": 1}, "ceiba_pentandra": {"seen": 1}, was: {"seen": 1}})
	guide.choose("axonopus_compressus")
	var small := portrait._camera.size
	t.check(portrait.visible and portrait._plant != null and small > 0.0, "a short grass has a portrait")
	guide.choose("ceiba_pentandra")
	t.check(portrait._plant.get_child(0).mesh.get_surface_count() == 2 and portrait._camera.size > small * 10.0, "the kapok has a trunk and crown and its own framing")
	guide.choose("victoria_amazonica")
	t.check(not portrait.visible, "no picture gives away an unknown plant")
	guide.choose(was)
	t.check(portrait.visible and portrait._plant == null and portrait._camera.projection == Camera3D.PROJECTION_PERSPECTIVE, "the animal view returns after a plant")
	var camera := portrait._camera
	var visible_radius := camera.position.length() * sin(deg_to_rad(camera.fov * 0.5))
	t.check(visible_radius > portrait._tiny.mesh.get_aabb().size.length() * 0.5, "the small animal fits as it turns")
	guide.free()
	var hud := Hud.new()
	_tree.root.add_child(hud)
	hud.size = Vector2(1280, 720)
	for role: String in Roles.ALL:
		_start(role)
		g.progress.growth = 0.1
		var h := Hud.new()
		_tree.root.add_child(h)
		h.setup(g, load(Hud.FONT))
		var w := h.font.get_string_size("Young " + Roles.ALL[role].name.to_lower(), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		t.check(h.status_box().size.x >= w + 20.0, "%s: the name fits on its plate" % role)
		h.free()
	hud.free()
