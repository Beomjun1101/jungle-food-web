extends RefCounted
## What is different when the game runs inside a web page.
func run(t) -> void:
	# what only the desktop engine knows stops a whole script in the browser
	var strange := []
	for dir: String in ["", "sim", "world", "ui", "actors"]:
		for f: String in DirAccess.get_files_at("res://" + dir):
			if not f.ends_with(".gd"): continue
			for line: String in FileAccess.get_file_as_string("res://" + dir.path_join(f)).split("\n"):
				line = line.get_slice("#", 0)
				if "RenderingDevice." in line or ": RenderingDevice" in line or "RenderingServer.get_rendering_device" in line: strange.append(f)
	t.check(strange.is_empty(), "no script uses words the browser version lacks %s" % [strange])
	var web := FoodWeb.load_file("res://data/food_web.json")
	var land := Land.new(7)
	var w := World.new()
	w.setup(land, web, 1, Forest.new(web, land, 7))
	var grains: Texture2D = w._ground.get_shader_parameter("sediment")
	t.check(grains != null and grains.get_size() == Vector2(512, 512) and grains.get_image().has_mipmaps(), "near soil keeps filtered levels for grazing views in a small texture")
	w.alone = true                                  # a web page has no helpers to grow the forest in the background
	w.focus(Vector3.ZERO)
	var most := 0
	for i in 12:
		var n := w.chunk_count()
		w.focus(Vector3.ZERO)
		most = maxi(most, w.chunk_count() - n)
	t.check(most == 1, "alone, the forest grows one square at a time, not many in one picture: %d" % most)
	t.check(w.ready_around(Vector3.ZERO), "the ground under you comes first")
	# Close during planting, even on machines that finished the last slice.
	var key := Vector2i(0, 2)
	var pending := w._job(key, 1, true, w._places(key))
	w._jobs.append(pending)
	w.free()
	t.check(pending.todo.is_empty(), "closing the forest releases unfinished planting callbacks")
	var s := SpeedCheck.new(1)
	t.check(s.quality == 1, "a web page starts its check at Medium")
	for i in 3000: if not s.done: s.step(1.0 / 20.0)
	t.check(s.done and s.quality == 0 and s.lines.size() == 2, "and still finds a picture that fits")
	var last := SpeedCheck.new(1)
	last.step(0.1)
	t.check(last.round_ == 1, "it does not go back to High")
