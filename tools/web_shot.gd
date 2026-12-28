extends SceneTree
## Picture of the food web screen. -- <species> <out.png>
func _init() -> void:
	var arg := OS.get_cmdline_user_args()
	var web := FoodWeb.load_file("res://data/food_web.json")
	var f := Forest.new(web, Land.new(7), 7)
	f.update(Vector2.ZERO, 48.0)
	var v := WebView.new()
	root.add_child(v)
	v.setup(web, f.region_at(Vector2.ZERO), "ocelot")
	v.selected = arg[0]
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(arg[1])
	quit()
