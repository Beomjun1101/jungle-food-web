extends SceneTree
## Draws up to 10 species, two views each, large and small animals:   bash tools/dev/sheet.sh out.png panthera_onca atta_cephalotes ...
func _init() -> void: _run.call_deferred()
func _run() -> void:
	RenderingServer.render_loop_enabled = false
	var a := OS.get_cmdline_user_args()
	var ids := a.slice(1)
	var known: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/coats.json"))
	for id in ids:
		if not known.has(id) and not TinyShapes.has(id):
			print("ERROR: no animal with the id ", id, " (ids are in data/species.json; plants: tools/plant_sheet.gd)"); quit(1); return
	var rows := ceili(ids.size() / 5.0)
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1550, rows * 540)
	var stage := Node3D.new(); root.add_child(stage)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.42, 0.47, 0.42)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.7, 0.76, 0.7); e.ambient_light_energy = 0.75
	var we := WorldEnvironment.new(); we.environment = e; stage.add_child(we)
	var sun := DirectionalLight3D.new(); sun.light_energy = 1.7; stage.add_child(sun); sun.look_at_from_position(Vector3(2, 4, 5), Vector3.ZERO)
	for i in ids.size():
		for view in 2:
			var n: Node3D; var box: AABB
			if TinyShapes.has(ids[i]):
				n = MeshInstance3D.new(); n.mesh = _true_colours(TinyShapes.of(ids[i], true)); box = n.mesh.get_aabb()
			else:
				var b := AnimalBody.make(ids[i], {"size": 1.0, "coat": 0.4, "boldness": 0.5}); n = b
				stage.add_child(b)
				for s in 30: b.animate(0.03)
				b.set_detail(0.5)
				box = AABB(Vector3(-b.length * 0.25, 0, -b.length * 0.5), Vector3(b.length * 0.5, b._height * b.size, b.length))
			var hold := Node3D.new(); stage.add_child(hold)
			if n.get_parent() != null: n.get_parent().remove_child(n)
			hold.add_child(n)
			n.position = -box.get_center()
			var s := 0.92 / maxf(maxf(box.size.x, box.size.z), box.size.y * 1.05)
			hold.basis = (Basis(Vector3.UP, PI / 2) if view == 0 else Basis(Vector3.RIGHT, 0.45) * Basis(Vector3.UP, PI - 0.6)).scaled(Vector3.ONE * s)
			hold.position = Vector3((i % 5) * 1.05, -(i / 5) * 1.83 - view * 0.86, 0)
		var l := Label.new(); l.text = ids[i]; l.position = Vector2((i % 5) * 310 + 8, (i / 5) * 540 + 4); root.add_child(l)
	var c := Camera3D.new(); stage.add_child(c); c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = 1.83 * rows; c.position = Vector3(2.1, -(rows * 1.83) * 0.5 + 0.55, 20); c.far = 60
	RenderingServer.render_loop_enabled = true
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[0])
	print("saved ", a[0]); quit()

## This renderer shows linear vertex colours too dark. The game itself will be put right after the merge.
func _true_colours(m: Mesh) -> Mesh:
	var out := ArrayMesh.new()
	for k in m.get_surface_count():
		var a := m.surface_get_arrays(k)
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
		for i in c.size(): c[i] = c[i].linear_to_srgb()
		a[Mesh.ARRAY_COLOR] = c
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_material(k, m.surface_get_material(k))
	return out
