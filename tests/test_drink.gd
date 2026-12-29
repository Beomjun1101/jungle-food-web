extends RefCounted
## Drinking works wherever there is water, and your own arms look whole from your eyes.
var g: Game
var p: Player
var _tree: SceneTree

func run(t) -> void:
	_tree = t
	_drink_anywhere(t)
	_arms(t)
	g.free()

func _start(role: String) -> void:
	if g != null: g.free()
	g = Game.new()
	_tree.root.add_child(g)
	g.set_process(false)
	g.headless_setup(7)
	g.progress = g.practise(role)
	g.begin()
	p = g.player
	g.wildlife.leave_all()
	g.step(0.02)

func _whole(n: Node3D) -> Transform3D:
	var x := n.transform
	var up := n.get_parent()
	while up is Node3D:
		x = up.transform * x
		up = up.get_parent()
	return x

## Whoever has to drink can do it with one press: from the bank, a step away from it, and standing in the water.
func _drink_anywhere(t) -> void:
	var dry := Vector3.INF; var wet := Vector3.INF; var deep := Vector3.INF
	for role: String in ["tapeti", "ocelot", "jaguar"]:
		_start(role)
		for i in 6000:         # the same places serve for all of them
			if dry != Vector3.INF and wet != Vector3.INF and deep != Vector3.INF: break
			var q := Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * sqrt(i + 1) * 2.0
			var h := g.world.ground(q)
			p.pos = Vector3(q.x, h, q.z)
			var at := p.shore() if dry == Vector3.INF and h > 0.02 and h < 0.6 else Vector3.INF
			if dry == Vector3.INF and at != Vector3.INF and Vector2(at.x - q.x, at.z - q.z).length() > 1.0 and g.world.clear_way(p.pos + Vector3(0, 0.2, 0), at + Vector3(0, 0.2, 0)): dry = p.pos
			if wet == Vector3.INF and h < -0.03 and h > -0.10: wet = p.pos
			if deep == Vector3.INF and h < -1.5: deep = Vector3(q.x, 0, q.z)
		for place: Array in [["a step from the water", dry], ["in shallow water", wet], ["while swimming", deep]]:
			p.pos = place[1]; p._y = p.pos.y; p._feed = 0.0; p._sip = false; p._feed_at = Vector3.INF
			p.input = {}
			p.water = 0.9
			g.step(0.02)
			g.wildlife.carcasses.clear()
			t.check(p.can_drink(), "%s %s: the sign to drink shows" % [role, place[0]])
			p.eat()
			t.check(p._sip and p.water > 0.97, "%s %s: one press and you drink, even with little thirst" % [role, place[0]])
			var before := p.pos
			for i in 130: g.step(0.02)
			if place[0] == "a step from the water": t.check(p.pos.distance_to(before) > 0.3 and p.shore() != Vector3.INF, "%s: you step up to the water (%.2f m)" % [role, p.pos.distance_to(before)])
			t.check(not p._sip, "%s %s: and then you can go on" % [role, place[0]])
	_start("tapeti")
	for i in 3000:
		var q := Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * sqrt(i + 1) * 3.0
		p.pos = Vector3(q.x, g.world.ground(q), q.z)
		if p.pos.y > 3.0 and p.shore() == Vector3.INF: break
	p.water = 0.3
	p.eat()
	t.check(not p.can_drink() and not p._sip, "far from water there is nothing to drink")

## The upper ends of your arms never show, wherever you look and whatever you do.
func _arms(t) -> void:
	for role: String in ["frog", "tapeti", "ocelot", "caiman", "jaguar"]:
		_start(role)
		p.swimming = false
		g.wildlife.leave_all()
		var tall := tan(deg_to_rad(p.camera.fov) * 0.5)
		var seen := 0
		for look: Array in [[0.0, 0.0, {}], [-0.45, 0.5, {}], [-0.9, 0.0, {}], [-0.6, 0.0, {"crouch": true}], [-1.2, 0.3, {"forward": 1.0}], [-1.45, 0.0, {}], [-0.8, -0.6, {"forward": 1.0, "sprint": true}]]:
			p.input = look[2]
			for i in 30:
				p.pitch = look[0]
				p.yaw += float(look[1]) * 0.05
				g.step(0.02)
				for leg: String in ["fr", "fl"]:
					var sk := p.body.skeleton
					var q := _whole(p.camera).affine_inverse() * (_whole(sk) * sk.get_bone_global_pose(sk.find_bone(leg + "_sleeve")).origin)
					if q.z < 0.0 and absf(q.y) < -q.z * tall and absf(q.x) < -q.z * tall * 2.4: seen += 1
		t.check(seen == 0, "%s: your arms have no open end in your sight (%d)" % [role, seen])
