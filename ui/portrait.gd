class_name Portrait
extends SubViewportContainer
## Shows a single rotating animal or plant, sharing the models of the current forest.

var _view := SubViewport.new()
var _stage := Node3D.new()
var _camera := Camera3D.new()
var _body: AnimalBody
var _role := ""
var _tiny: MeshInstance3D
var _plant: Node3D
var _plant_size := Vector2.ZERO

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
	_view.size_changed.connect(_fit_plant)
	for l: Array in [[Vector3(-0.8, -1.0, -0.5), 2.6, Color(1.0, 0.92, 0.78)], [Vector3(1.0, -0.2, 0.7), 0.9, Color(0.55, 0.75, 0.95)]]:
		var d := DirectionalLight3D.new()
		d.light_energy = l[1]
		d.light_color = l[2]
		_view.add_child(d)
		d.look_at_from_position(-l[0], Vector3.ZERO)

func show_role(r: String) -> void: show_kind(Roles.ALL[r].kind)

func show_kind(kind: String, library: PlantLibrary = null) -> void:
	if kind == _role: return
	_role = kind
	if _body != null: _body.queue_free()
	if _tiny != null: _tiny.queue_free()
	if _plant != null: _plant.queue_free()
	_body = null; _tiny = null; _plant = null
	if library != null and library.looks.has(kind):
		_show_plant(library, library.looks[kind])
		return
	_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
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
	# Start side-on for markings that are only visible underneath the hindwing.
	var folded := kind in ["caligo_idomeneus", "diaethria_clymena"]
	var eye := Vector3(0, 0.62, 3.55) if folded else Vector3(0, 1.7, 2.5)
	# Keep the bounding sphere within the vertical field of view as it turns.
	var distance := L * 1.04 / sin(deg_to_rad(_camera.fov * 0.5))
	_camera.look_at_from_position(eye.normalized() * distance, Vector3.ZERO)
	_stage.rotation.y = PI * 0.5 if folded else 2.5

## Only the selected tree needs a mesh of its own. Keep its crown and trunk together
## and use the forest's materials. Smaller plants already have reusable meshes.
func _show_plant(library: PlantLibrary, look: Dictionary) -> void:
	_plant = Node3D.new()
	_stage.add_child(_plant)
	var box := build_plant(_plant, library, look)
	_plant.position = -box.get_center()
	_stage.rotation.y = 0.65
	# A tall tree is seen nearly level, a water lily from above. Allow a full turn.
	var width := Vector2(box.size.x, box.size.z).length()
	var angle := lerpf(0.85, 0.12, clampf(box.size.y / width, 0.0, 1.0))
	_plant_size = Vector2(width, box.size.y * cos(angle) + width * sin(angle))
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	var distance := maxf(1.0, box.size.length())
	_camera.near = 0.01
	_camera.far = distance * 2.0
	_camera.look_at_from_position(Vector3(0, sin(angle), cos(angle)) * distance, Vector3.ZERO)
	_fit_plant()

func _fit_plant() -> void:
	if _plant == null: return
	_camera.size = maxf(_plant_size.y, _plant_size.x * _view.size.y / maxf(_view.size.x, 1.0)) * 1.08

func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	_stage.rotation.y += dt * 0.25
	if _body != null: _body.animate(dt)


## The same supported, centred model for a field-guide portrait and a living shoot.
static func build_plant(model_root: Node3D, library: PlantLibrary, look: Dictionary) -> AABB:
	var box := AABB()
	if look.has("trees"):
		var tree: Dictionary = look.trees[0]
		var level: Dictionary = tree.levels[1]
		var bake := Bake.new()
		var tone := Color(0.1, 0.0, 0.4, 0.5)
		bake.add(look.bark, level.trunk, Transform3D.IDENTITY, tone, Vector3.ZERO, tree.height, look.bark_tint)
		bake.add(look.crown, level.crown, Transform3D.IDENTITY, tone, Vector3.ZERO, tree.height, look.tone)
		var tree_model := MeshInstance3D.new()
		var surfaces := library.surfaces.duplicate()
		surfaces[look.crown] = surfaces[look.crown].duplicate()
		surfaces[look.crown].set_shader_parameter("portrait", true)
		tree_model.mesh = bake.mesh(surfaces)
		model_root.add_child(tree_model)
		box = tree_model.mesh.get_aabb()
	else:
		for part: Array in look.variants[0]:
			var model := MeshInstance3D.new()
			model.mesh = part[0]
			model.basis = part[2]
			var mat: ShaderMaterial = part[1].duplicate()
			mat.set_shader_parameter("portrait", true)
			var tone: Color = look.tone
			mat.set_shader_parameter("guide_tint", Vector3(tone.r, tone.g, tone.b))
			model.material_override = mat
			model_root.add_child(model)
			var bounds := model.transform * model.mesh.get_aabb()
			box = bounds if model_root.get_child_count() == 1 else box.merge(bounds)
	# A short section of bark gives the isolated shelves their natural support.
	if look.grows == "wood":
		var h := maxf(box.size.y * 1.5, 0.065)
		var r := box.size.x * 0.48
		var timber := CylinderMesh.new()
		timber.top_radius = r * 0.97
		timber.bottom_radius = r
		timber.height = h
		timber.radial_segments = 18
		var bark := StandardMaterial3D.new()
		bark.albedo_texture = load("res://assets/textures/bark_brown_02_diff.jpg")
		bark.albedo_color = Color("a89e8f")
		var log_piece := MeshInstance3D.new()
		log_piece.material_override = bark
		log_piece.mesh = timber
		log_piece.position = Vector3(0.0, box.get_center().y, -r * 0.94)
		model_root.add_child(log_piece)
		box = box.merge(log_piece.transform * timber.get_aabb())
	return box
