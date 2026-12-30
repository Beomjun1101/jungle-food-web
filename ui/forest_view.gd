extends Camera3D
## The start screen looks across the actual clearing. The speed check still
## runs the animal's walk, but the view does not borrow its head or its stride.
var _origin := Vector3.ZERO
var _heading := 0.0
var _phase := 0.0

func frame(w: World, player: Player) -> void:
	_phase = 0.0
	far = player.camera.far
	fov = 60.0
	near = 0.065
	var at := player.pos
	if player.is_fish() and at.y < -0.06:
		position = at
		near = minf(0.03, player.camera.near)
		rotation = Vector3(0.0,player.yaw,0.0)
		return
	at.y = maxf(0.0,w.ground(at)) + 1.26
	at = w.push_out(at, 0.94)
	at.y = maxf(0.0,w.ground(at)) + 1.26
	_origin = at
	var trunks := w.trees_near(at, 10.0)
	# Leave room for the slow pan to either side. Prefer a path with
	# trees framing the edges over one ending in a close expanse of bark.
	var best := -INF
	for i in 24:
		var yaw := player.yaw + TAU * i / 24.0
		var ahead := Vector2(-sin(yaw),-cos(yaw))
		var score := cos(yaw - player.yaw) * 0.08
		for tree: Dictionary in trunks:
			var d := Vector2(tree.at.x - at.x, tree.at.z - at.z)
			var along := d.dot(ahead)
			if along <= 0.0: continue
			var gap: float = absf(d.cross(ahead)) - tree.r * 1.25
			var width := 0.5 + 0.57 * along
			if gap < width:
				score -= (1.0 - gap / width) * (0.12 + tree.r) / (0.12 + along * along)
		if score > best:
			best = score
			_heading = yaw
	pan(0.0)

func pan(dt: float) -> void:
	_phase += minf(0.12, dt) * 0.24
	var slide := sin(_phase)
	var right := Vector3(cos(_heading), 0, -sin(_heading))
	position = _origin + right * slide * 0.23
	rotation = Vector3(-0.086, _heading + slide * 0.15, 0.0)
