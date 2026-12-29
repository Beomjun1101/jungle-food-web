class_name Portrait
extends SubViewportContainer
## Shows one animal alive on a small patch of ground, slowly turning, while you decide.

var _view := SubViewport.new()
var _stage := Node3D.new()
var _camera := Camera3D.new()
var _body: AnimalBody
var _role := ""
var _tiny: MeshInstance3D

func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_view)
	_view.add_child(_stage)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.74, 0.62)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	_camera.environment = env
	_view.add_child(_camera)
	for l: Array in [[Vector3(-0.8, -1.0, -0.5), 2.6, Color(1.0, 0.92, 0.78)], [Vector3(1.0, -0.2, 0.7), 0.9, Color(0.55, 0.75, 0.95)]]:
		var d := DirectionalLight3D.new()
		d.light_energy = l[1]
		d.light_color = l[2]
		_view.add_child(d)
		d.look_at_from_position(-l[0], Vector3.ZERO)

func show_role(r: String) -> void: show_kind(Roles.ALL[r].kind)

func show_kind(kind: String) -> void:
	if kind == _role: return
	_role = kind
	if _body != null: _body.queue_free()
	if _tiny != null: _tiny.queue_free()
	_body = null; _tiny = null
	if TinyShapes.has(kind):
		_show_tiny(kind)
		return
	_body = AnimalBody.make(kind, {"coat": 0.4, "size": 1.0})
	_stage.add_child(_body)
	_body.set_detail(0.5)
	var L := _body.length
	var mid: float = _body._rest[_body._i.head].y * _body.size * 0.55
	_camera.near = L * 0.05
	_camera.far = L * 12.0
	_camera.fov = 32
	_camera.position = Vector3(0, mid + L * 0.35, L * 1.95)
	_camera.look_at_from_position(_camera.position, Vector3(0, mid, 0))
	_stage.rotation.y = 0.9

## A small animal, as through a glass.
func _show_tiny(kind: String) -> void:
	_tiny = MeshInstance3D.new()
	_tiny.mesh = TinyShapes.of(kind, true)
	_stage.add_child(_tiny)
	var box := _tiny.mesh.get_aabb()
	_tiny.position = -box.get_center()
	var L := box.size.length() * 0.5
	_camera.near = 0.02
	_camera.far = 20.0
	_camera.fov = 32
	_camera.look_at_from_position(Vector3(0, L * 1.7, L * 2.5), Vector3.ZERO)
	_stage.rotation.y = 2.5

func _process(dt: float) -> void:
	if _tiny != null: _stage.rotation.y += dt * 0.25
	if _body == null or not is_visible_in_tree(): return
	_stage.rotation.y += dt * 0.25
	_body.animate(dt)
