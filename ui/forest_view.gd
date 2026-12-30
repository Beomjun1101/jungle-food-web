extends Camera3D
## The start screen looks across the actual clearing. The speed check still
## runs the animal's walk, but the view does not borrow its head or its stride.
var _origin := Vector3.ZERO
var _heading := 0.0
var _phase := 0.0

func frame(w: World, player: Player) -> void:
	_phase = 0.0
	# The camera in a saved ant tunnel can only see a few centimetres.
	far = Player.FOREST_FAR
	fov = 60.0
	near = 0.065
	var at := player.pos
	if player.is_fish() and at.y < -0.06:
		position = at
		near = minf(0.03, player.camera.near)
		rotation = Vector3(0.0,player.yaw,0.0)
		return
	at.y = maxf(0.0,w.ground(at)) + 1.26
	var trunks := w.trees_near(at, 12.0)
	var plants := w.understory_near(at, 6.0)
	# Test a few nearby clearings as well as the animal's own position.
	# A leaf over the lens cannot be avoided just by turning in place.
	var best := -INF
	for step in 9:
		var eye := at
		if step > 0:
			eye += Vector3.RIGHT.rotated(Vector3.UP, step * TAU / 8.0) * 1.85
		eye = w.push_out(eye, 0.94)
		eye.y = maxf(0.0, w.ground(eye)) + 1.26
		var open := _opening(eye, player.yaw, trunks, plants)
		var score := open.y - eye.distance_to(at) * 0.04
		if score > best:
			best = score
			_origin = eye
			_heading = open.x
	pan(0.0)

func _opening(eye: Vector3, facing: float, trunks: Array, plants: Array[AABB]) -> Vector2:
	# Project the leaf masses and trunks onto the horizontal plane. Keep
	# enough room for the width of the lens and the slow lateral pan.
	var obstacles: Array[Vector3] = []
	var penalty := 0.0
	for tree: Dictionary in trunks:
		obstacles.append(Vector3(tree.at.x - eye.x, tree.r * 1.25, tree.at.z - eye.z))
	for box in plants:
		var d := box.get_center() - eye
		var r := maxf(box.size.x, box.size.z) * 0.48
		var distance := Vector2(d.x, d.z).length() - r
		var front := maxf(distance, 0.0)
		if front > 3.3 or box.end.y < eye.y - 0.28 - front * 0.42 or box.position.y > eye.y + 0.25 + front * 0.25: continue
		if distance < 0.5: penalty += (0.5 - distance) * 3.0
		obstacles.append(Vector3(d.x, r, d.z))
	var best := Vector2(0.0, -INF)
	for i in 24:
		var yaw := facing + TAU * i / 24.0
		var ahead := Vector2(-sin(yaw), -cos(yaw))
		var score := cos(yaw - facing) * 0.08 - penalty
		for o in obstacles:
			var d := Vector2(o.x, o.z)
			var along := d.dot(ahead)
			# A plant centred just behind the eye can still enter the pan.
			if along <= -o.y: continue
			var gap := absf(d.cross(ahead)) - o.y
			var width := 0.45 + 0.80 * maxf(0.0, along)
			if gap < width:
				score -= (1.0 - gap / width) * (0.12 + o.y) / (0.12 + along * along)
		if score > best.y: best = Vector2(yaw, score)
	return best

func pan(dt: float) -> void:
	_phase += minf(0.12, dt) * 0.24
	var slide := sin(_phase)
	var right := Vector3(cos(_heading), 0, -sin(_heading))
	position = _origin + right * slide * 0.23
	rotation = Vector3(-0.086, _heading + slide * 0.15, 0.0)
