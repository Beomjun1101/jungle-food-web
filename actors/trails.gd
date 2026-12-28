class_name Trails
extends MultiMeshInstance3D
## Where animals walked. Each one leaves its smell on the ground step by step; it is strong at
## first and fades within minutes, sooner in rain. Only a jaguar's nose finds it.

const MOST := 900
const LASTS := 150.0            ## seconds until a trail is gone (a tenth of a day)
const SHOWN := 260

var game: Game
var marks: Array = []           ## {species, name, x, z (whole world), yaw, age, blood, kg}
var _last: Dictionary = {}      ## actor id -> where it left its last mark
var _wait := 0.0

func setup(g: Game) -> void:
	game = g
	var q := QuadMesh.new()
	q.center_offset = Vector3(0, 0.5, 0)
	q.subdivide_depth = 4
	var m := ShaderMaterial.new()
	m.shader = preload("res://world/trail.gdshader")
	m.render_priority = 1
	q.material = m
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = q
	multimesh.instance_count = SHOWN
	multimesh.visible_instance_count = 0
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -9999, Vector3.ONE * 19998)

func forget() -> void:
	marks.clear()
	_last.clear()

func leave(who: String, at: Vector3, yaw: float, blood: bool, age := 0.0, name_ := "", kg := 10.0) -> void:
	marks.append({"species": who, "name": name_ if name_ != "" else game.web.species[who].name, "x": game.world.gx(at.x), "z": game.world.gz(at.z), "yaw": yaw, "age": age, "blood": blood, "kg": kg})
	if marks.size() > MOST: marks.remove_at(0)

func strength(m: Dictionary) -> float: return clampf(1.0 - m.age / (LASTS * (1.6 if m.blood else 1.0)), 0.0, 1.0)
func at(m: Dictionary) -> Vector3:
	var p := Vector3(m.x - game.world.origin.x * World.SHIFT, 0, m.z - game.world.origin.y * World.SHIFT)
	p.y = game.world.ground(p)
	return p

func step(dt: float) -> void:
	var rain: float = game.forest.weather.rain
	for m: Dictionary in marks: m.age += dt * (1.0 + 2.5 * rain)
	while not marks.is_empty() and strength(marks[0]) <= 0.0: marks.remove_at(0)
	marks = marks.filter(func(m: Dictionary) -> bool: return m.age < LASTS * 1.6) if marks.size() > 0 and Engine.get_process_frames() % 30 == 0 else marks
	for n: Wildlife.Actor in game.wildlife.actors:
		if n.life != Wildlife.Life.GROUND: continue
		var here := Vector2(game.world.gx(n.pos.x), game.world.gz(n.pos.z))
		if not _last.has(n.id):
			_came_from(n)
			_last[n.id] = here
			continue
		var gone: Vector2 = here - _last[n.id]
		if gone.length() < 0.5 + minf(n.body.length, 1.2) * 0.4: continue
		_last[n.id] = here
		if game.world.ground(n.pos) > 0.02: leave(n.a.species, n.pos, atan2(-gone.x, -gone.y), n.bleed > 0.0 or n.a.health < 0.6, 0.0, n.kind.name, n.kind.kg)
	if _last.size() > 200: _last.clear()
	_wait -= dt
	if _wait <= 0.0:
		_wait = 0.3
		show_for(game.player)

## An animal you meet did not fall from the sky: a winding trail leads to where it stands.
func _came_from(n: Wildlife.Actor) -> void:
	var p := n.pos
	var yaw := n.yaw
	var gap := 0.6 + minf(n.body.length, 1.2) * 0.4
	var way := []
	for i in 22:
		p += Vector3(sin(yaw), 0, cos(yaw)) * gap      # backwards
		if game.world.ground(p) < 0.05: break
		way.append([p, yaw, (i + 1) * gap / maxf(n.slow, 0.15)])
		yaw += sin(i * 0.7 + n.id) * 0.22
	way.reverse()
	for w: Array in way: leave(n.a.species, w[0], w[1], false, minf(w[2] * 1.6 + 4.0, LASTS * 0.85), n.kind.name, n.kind.kg)

## The strongest trail near a place, or nothing.
func near(p: Vector3, reach: float) -> Dictionary:
	var best := {}
	var most := 0.0
	var x := game.world.gx(p.x)
	var z := game.world.gz(p.z)
	for m: Dictionary in marks:
		var d := Vector2(m.x - x, m.z - z).length()
		if d > reach: continue
		var v := strength(m) * (1.0 - d / reach * 0.5) * (1.5 if m.blood else 1.0)
		if v > most: most = v; best = m
	return best

func words(m: Dictionary) -> String:
	var s := strength(m)
	return "%s trail: %s" % [("Fresh" if s > 0.7 else ("Old" if s < 0.35 else "Clear")) if not m.blood else "Blood", m.name.to_lower()]

func show_for(p: Player) -> void:
	visible = game.alive and p.role == "jaguar" and not p.swimming
	if not visible: return
	var reach := lerpf(11.0, 20.0, p.growth())
	var x := game.world.gx(p.pos.x)
	var z := game.world.gz(p.pos.z)
	var k := 0
	for i in range(marks.size() - 1, -1, -1):
		var m: Dictionary = marks[i]
		var d := Vector2(m.x - x, m.z - z).length()
		if d > reach: continue
		var big := clampf(0.22 + 0.09 * pow(m.kg, 0.3), 0.26, 0.58)
		var spot := at(m)
		multimesh.set_instance_transform(k, Transform3D(Basis(Vector3.UP, m.yaw).scaled(Vector3.ONE * big), spot))
		var c := Color(0.85, 0.16, 0.10) if m.blood else Color(0.95, 0.66, 0.28)
		multimesh.set_instance_color(k, Color(c, strength(m) * (1.0 - pow(d / reach, 3.0))))
		k += 1
		if k >= SHOWN: break
	multimesh.visible_instance_count = k
