class_name Rainfall
extends Node3D
## Rain you see: drops in the air and small crowns where they hit the ground. After rain, single
## drops still fall from the leaves.

const DROPS := [90, 190, 340]       ## pieces of 16 drops
const CROWNS := [14, 34, 60]
var game: Game
var _drops := MultiMeshInstance3D.new()
var _crowns := MultiMeshInstance3D.new()
var _next := 0
var _pending := 0.0
var _quality := -1
var _rng := RandomNumberGenerator.new()

func setup(g: Game) -> void:
	game = g
	_rng.seed = 3
	_fill(_drops, _many(), preload("res://world/rain.gdshader"), DROPS[2])
	var ring := QuadMesh.new()
	ring.size = Vector2(0.05, 0.05)
	_fill(_crowns, ring, preload("res://world/splash.gdshader"), CROWNS[2])
	for i in DROPS[2]: 
		_drops.multimesh.set_instance_transform(i, Transform3D())
		_drops.multimesh.set_instance_custom_data(i, Color(_rng.randf(), _rng.randf(), _rng.randf(), _rng.randf()))
	for i in CROWNS[2]:
		_crowns.multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(0, -99, 0)))
		_crowns.multimesh.set_instance_custom_data(i, Color(_rng.randf(), 0, 0))
	step(0.0)

func _many() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 16:
		var where := Color(_rng.randf(), _rng.randf(), _rng.randf(), i / 16.0)
		for v: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(0, 1), Vector2(1, 0), Vector2(1, 1)]:
			st.set_color(where)
			st.set_uv(v)
			st.add_vertex(Vector3(v.x - 0.5, v.y - 0.5, 0))
	st.index()  # share the two corners common to both triangles of each drop
	return st.commit()

func _fill(n: MultiMeshInstance3D, q: Mesh, shader: Shader, many: int) -> void:
	var m := ShaderMaterial.new()
	m.shader = shader
	n.material_override = m
	n.multimesh = MultiMesh.new()
	n.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	n.multimesh.use_custom_data = true
	n.multimesh.use_colors = true       # without them browser graphics lose the colours that place each drop
	n.multimesh.mesh = q
	n.multimesh.instance_count = many
	for i in many: n.multimesh.set_instance_color(i, Color.WHITE)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3.ONE * -9999, Vector3.ONE * 19998)
	add_child(n)

func step(dt: float, extent := 0.0) -> void:
	var w: Dictionary = game.forest.weather
	var fish := game.player.camera.position.y < 0.0 if game.using_field_body else game.player.is_fish()
	var rain := falling(w)
	# Submit only the occupied part of the field. The shader thins the final group of 16.
	if _quality != game.quality:
		_quality = game.quality
		(_drops.material_override as ShaderMaterial).set_shader_parameter("groups", float(DROPS[_quality]))
	var groups := ceili(DROPS[_quality] * rain) if not fish and rain > 0.004 else 0
	var crowns := int(CROWNS[_quality] * minf(1.0, w.rain * 1.5)) if not fish and w.rain > 0.05 else 0
	_drops.visible = groups > 0
	_crowns.visible = crowns > 0
	if _drops.multimesh.visible_instance_count != groups: _drops.multimesh.visible_instance_count = groups
	if _crowns.multimesh.visible_instance_count != crowns: _crowns.multimesh.visible_instance_count = crowns
	if crowns == 0:
		_pending = 0.0
		_next = 0
		return
	# Refresh the visible rings about once a second. Each needs five ground samples.
	# Spread them over frames and discard any backlog after a long pause.
	_pending = minf(4.0, _pending + dt * crowns)
	var count := int(_pending)
	if count == 0: return
	_pending -= count
	_next %= crowns
	var near := clampf((extent if extent > 0.0 else game.player.body.length) * 3.0, 0.6, 3.0)
	for k in count:
		var a := _rng.randf() * TAU
		var p := game.player.pos + Vector3(cos(a), 0, sin(a)) * (near * 0.3 + near * 1.6 * sqrt(_rng.randf()))
		var h := game.world.ground(p)
		p.y = maxf(h, 0.0) + 0.006
		var up := game.world.slope(p) if h > 0.0 else Vector3.UP
		var side := up.cross(Vector3.FORWARD).normalized()
		_crowns.multimesh.set_instance_transform(_next, Transform3D(Basis(side, up.cross(side), up).scaled(Vector3.ONE * clampf(near * 0.5, 0.25, 1.0)), p))
		_next = (_next + 1) % crowns

## Part of the drops in the air: rain, or only what the wet leaves let go.
static func falling(w: Dictionary) -> float:
	return clampf(maxf(w.rain, 0.035 * smoothstep(0.55, 0.9, float(w.get("wet", 0.0)))), 0.0, 1.0)
