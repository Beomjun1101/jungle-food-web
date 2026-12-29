extends SceneTree
## -- <group> <out.png> or -- all <folder>. Use the same meshes and lighting as the guide.
const TILE := Vector2i(320, 256)
const COLS := 4

func _init() -> void: _run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	RenderingServer.render_loop_enabled = false
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(640, 512)
	var web := FoodWeb.load_file("res://data/food_web.json")
	var lib := PlantLibrary.of(web, 7)
	var portrait := Portrait.new()
	root.add_child(portrait)
	portrait.size = Vector2(TILE.x, TILE.y - 32)
	portrait.set_process(false)
	portrait._view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var groups := ["grass", "leaves", "canopy", "treefruit", "fruit", "flowers", "waterplants", "fungi"] if args[0] == "all" else [args[0]]
	var bad := []
	for group: String in groups:
		var plants := web.kinds_of(group)
		var sheet := Image.create(COLS * TILE.x, ceili(float(plants.size()) / COLS) * TILE.y, false, Image.FORMAT_RGBA8)
		sheet.fill(Color("112522"))
		for i in plants.size():
			var id: String = plants[i].id
			portrait.show_kind(id, lib)
			await process_frame
			var pos := Vector2i(i % COLS, i / COLS) * TILE
			var tris := 0
			for model: MeshInstance3D in portrait._plant.get_children():
				if not model.mesh is ArrayMesh: continue  # skip the guide-only piece of wood
				for s in model.mesh.get_surface_count():
					tris += maxi(model.mesh.surface_get_array_index_len(s), model.mesh.surface_get_array_len(s)) / 3
			print("PLANT ", id, " ", tris)
			for angle: float in [0.65, 2.2, 3.79, 5.34]:
				portrait._stage.rotation.y = angle
				RenderingServer.force_draw(false)
				var img := portrait._view.get_texture().get_image()
				img.convert(Image.FORMAT_RGBA8)
				var r := img.get_used_rect()
				if not r.has_area() or r.position.x < 1 or r.position.y < 1 or r.end.x >= img.get_width() or r.end.y >= img.get_height(): bad.append(id)
				if angle == 0.65:
					sheet.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), pos)
			var label := Label.new()
			root.add_child(label)
			label.add_theme_font_size_override("font_size", 16)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.size = Vector2(TILE.x, 30)
			label.position.y = TILE.y
			label.text = id.replace("_", " ")
			await process_frame
			RenderingServer.force_draw(false)
			var line := root.get_texture().get_image()
			line.convert(Image.FORMAT_RGBA8)
			sheet.blit_rect(line, Rect2i(0, TILE.y, TILE.x, 30), pos + Vector2i(0, TILE.y - 30))
			label.free()
		var file := args[1].path_join(group + ".png") if args[0] == "all" else args[1]
		if sheet.save_png(file) != OK: bad.append(file)
	print("Empty, cropped or unwritten: ", bad)
	quit(0 if bad.is_empty() else 1)
