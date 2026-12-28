extends SceneTree
## Works out where each group sits in the food web screen, once, for data/web_layout.json.
func _init() -> void:
	var v := WebView.new()
	v.web = FoodWeb.load_file("res://data/food_web.json")
	if FileAccess.file_exists("res://data/web_layout.json"): DirAccess.remove_absolute("res://data/web_layout.json")
	v._layout()
	var out := {}
	for id: String in v._pos: out[id] = [snappedf(v._pos[id].x, 0.0001), snappedf(v._pos[id].y, 0.0001)]
	FileAccess.open("res://data/web_layout.json", FileAccess.WRITE).store_string(JSON.stringify(out, "", true))
	print("%d groups placed" % out.size())
	v.free()
	quit()
