extends RefCounted
## Growing the forest in small steps, and the lighter plants that stand far from you.
func run(t) -> void:
	var g := Game.new()
	g.setup(7, 1, 1)
	var bad := []
	var saved := 0.0; var whole := 0.0
	for id: String in g.world.library.looks:
		var l: Dictionary = g.world.library.looks[id]
		if not l.has("sparse"): continue
		for i in l.far.size(): for j in l.far[i].size():
			var a: Array = l.far[i][j][0]; var b: Array = l.sparse[i][j][0]
			if a[Mesh.ARRAY_VERTEX].is_empty(): continue
			var ix: PackedInt32Array = b[Mesh.ARRAY_INDEX]
			var n: int = b[Mesh.ARRAY_VERTEX].size()
			whole += a[Mesh.ARRAY_INDEX].size(); saved += ix.size()
			var good: bool = not ix.is_empty() and ix.size() <= a[Mesh.ARRAY_INDEX].size() and b[Mesh.ARRAY_NORMAL].size() == n and b[Mesh.ARRAY_TEX_UV].size() == n
			for k in ix: if k < 0 or k >= n: good = false
			var p := _box(a[Mesh.ARRAY_VERTEX]); var q := _box(b[Mesh.ARRAY_VERTEX])
			if q.get_longest_axis_size() < p.get_longest_axis_size() * 0.7 or q.get_longest_axis_size() > p.get_longest_axis_size() * 1.5: good = false
			if not good: bad.append("%s %d %d (%.2f of its size)" % [id, i, j, q.get_longest_axis_size() / maxf(p.get_longest_axis_size(), 0.0001)])
	t.check(whole > 0 and bad.is_empty(), "far plants keep their size and have no broken corners %s" % str(bad.slice(0, 8)))
	t.check(saved < whole * 0.6, "and are lighter (%.2f)" % (saved / maxf(whole, 1.0)))

	g.progress = g.practise("ocelot")
	g.world.patient = true
	g.begin()
	var w := g.world
	t.check(w.ready_around(g.player.pos), "the ground under you is there at once")
	t.check(w.chunk_count() < pow(2 * w.radius() + 1, 2), "the rest is not waited for (%d squares)" % w.chunk_count())
	var last := 0.0; var back := false; var tries := 0
	while last < 1.0 and tries < 4000:
		var part := w.fill(g.player.pos, 20)
		if part < last: back = true
		last = part; tries += 1
	t.check(last == 1.0 and not back, "it grows to the end, and the bar only moves forward (%.2f after %d)" % [last, tries])
	t.check(w.chunk_count() == int(pow(2 * w.radius() + 1, 2)), "then every square stands")
	# walk one and a half squares: the squares you come near to get all their leaves
	var p: Vector3 = g.player.pos + Vector3(36, 0, 0)
	tries = 0
	while w.fill(p, 20) < 1.0 and tries < 4000: tries += 1
	var c := Vector2i(floori(w.gx(p.x) / World.CHUNK), floori(w.gz(p.z) / World.CHUNK))
	var rough := 0
	for x in range(-1, 2): for z in range(-1, 2): if not w._chunks[c + Vector2i(x, z)].fine: rough += 1
	t.check(rough == 0, "plants near you have all their leaves (%d squares do not)" % rough)
	g.free()

func _box(v: PackedVector3Array) -> AABB:
	var b := AABB(v[0], Vector3.ZERO)
	for p in v: b = b.expand(p)
	return b
