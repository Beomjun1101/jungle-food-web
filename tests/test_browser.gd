extends RefCounted
## What is different when the game runs inside a web page.
func run(t) -> void:
	var web := FoodWeb.load_file("res://data/food_web.json")
	var land := Land.new(7)
	var w := World.new()
	w.setup(land, web, 1, Forest.new(web, land, 7))
	w.alone = true                                  # a web page has no helpers to grow the forest in the background
	w.focus(Vector3.ZERO)
	var most := 0
	for i in 12:
		var n := w.chunk_count()
		w.focus(Vector3.ZERO)
		most = maxi(most, w.chunk_count() - n)
	t.check(most == 1, "alone, the forest grows one square at a time, not many in one picture: %d" % most)
	t.check(w.ready_around(Vector3.ZERO), "the ground under you comes first")
	w.free()
	var s := SpeedCheck.new(1)
	t.check(s.quality == 1, "a web page starts its check at Medium")
	for i in 3000: if not s.done: s.step(1.0 / 20.0)
	t.check(s.done and s.quality == 0 and s.lines.size() == 2, "and still finds a picture that fits")
	var last := SpeedCheck.new(1)
	last.step(0.1)
	t.check(last.round_ == 1, "it does not go back to High")
