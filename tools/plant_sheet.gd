extends SceneTree
## Picture of every plant species in one group side by side. -- <group> <out.png>
func _init() -> void: _run.call_deferred()
func _run() -> void:
	RenderingServer.render_loop_enabled = false  # still picture: draw one frame only
	var a := OS.get_cmdline_user_args()
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1200, 560)
	var web := FoodWeb.load_file("res://data/food_web.json")
	var lib := PlantLibrary.new(web, 7)
	var at := Atmosphere.new()
	root.add_child(at)
	at.setup(0)
	at.fog_on = false
	at.apply(DayCycle.new(9.0), {"rain": 0.2, "mist": 0.0, "warmth": 0.5, "wind": Vector2(0.3, 0)}, 0.0)
	var x := 0.0
	var top := 0.0
	for k: Dictionary in web.kinds_of(a[0]):
		var l: Dictionary = lib.looks[k.id]
		var box := AABB()
		for part: Array in l.variants[0]: box = box.merge(Transform3D(part[2]) * part[0].get_aabb())
		x += box.size.x * 0.5
		for part: Array in l.variants[0]:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = part[0]
			mm.instance_count = 1
			mm.set_instance_transform(0, Transform3D(part[2], Vector3(x, 0, 0)))
			mm.set_instance_custom_data(0, Color(0.1, 0.2, 0.4, 0.5))
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.material_override = part[1]
			root.add_child(mi)
		x += box.size.x * 0.5 + 0.02
		top = maxf(top, box.end.y)
	var c := Camera3D.new()
	root.add_child(c)
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = maxf(top * 1.1, x * 560.0 / 1200.0)
	c.position = Vector3(x * 0.5, c.size * 0.42, 60)
	c.rotation_degrees.x = -4.0
	c.position.y += 4.2
	c.far = 200
	RenderingServer.render_loop_enabled = true
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[1])
	quit()
