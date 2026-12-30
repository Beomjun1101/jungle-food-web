extends Node3D
## Only the parts ahead of the eyes. The elbow stays low while the outer
## segments sample the trail in independent arcs on either side of the view.

var _kind: String
var _clock := 0.0
var _parts: Array[MeshInstance3D] = []
var _arms: Array[MeshInstance3D] = []
var _tips: Array[MeshInstance3D] = []
var _jaws: Array[MeshInstance3D] = []
var _leaf: MeshInstance3D
var _ration: MeshInstance3D
var _layer := 0

func _start() -> TinyShapes:
	var part := TinyShapes.new()
	part.st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return part

func _finish(part: TinyShapes, parent: Node3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	part.st.set_material(TinyShapes._mat("shell"))
	node.mesh = part.st.commit()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	_parts.append(node)
	return node

func setup(kind: String) -> void:
	hide()
	_kind = kind
	var palette: Array = TinyShapes.KINDS[kind][3]
	var shell := Color(palette[2]).srgb_to_linear()
	var jaw := Color(palette[1]).darkened(0.31).srgb_to_linear()
	var trap: bool = TinyShapes.KINDS[kind][4].has("trap")
	for side: float in [-1.0, 1.0]:
		var arm := _start()
		arm.limb([Vector3(-side * 0.24,-0.35,0.08), Vector3(-side * 0.08,-0.09,0.02), Vector3.ZERO],0.016,0.009,shell,8)
		arm.ball(Vector3.ZERO,Vector3(0.014,0.016,0.014),shell.lightened(0.012))
		_arms.append(_finish(arm,self))
		var tip := _start()
		var a := Vector3.ZERO
		for i in range(1, 9):
			var t := i / 8.0
			var b := Vector3(-side * (0.12 * t * t - 0.032 * t), 0.35 * t - 0.096 * t * t, -t * 0.136)
			var r := lerpf(0.009,0.005,t)
			tip.limb([a,a.lerp(b,0.23),b],r * 0.87,r,shell.lightened(0.018 * t),7)
			tip.ball(b, Vector3.ONE * r * (1.29 if i == 8 else 1.04),shell.darkened(0.26),Basis(),6)
			a = b
		_tips.append(_finish(tip,_arms.back()))
		var tooth := _start()
		var bend := Vector3(side * (0.046 if trap else 0.01),0.12,-0.034)
		tooth.limb([Vector3.ZERO,bend,Vector3(-side * 0.089,0.165,-0.061)],0.044,0.003,jaw,8)
		_jaws.append(_finish(tooth,self))

	var cutting := _start()
	var mid := Vector3(0.24,0.255,-0.055)
	var edge := [Vector3(0.025,0.135,0),Vector3(0.145,0.223,-0.012),mid,Vector3(0.223,0.145,-0.01),Vector3(0.12,0.041,0.02)]
	var vein := Color("9baa4a").srgb_to_linear()
	for i in 4:
		cutting.sheet([Vector3.ZERO,edge[i],edge[i+1]], Color(["466b25","577d32","3b6223","42672a"][i]).srgb_to_linear(),Vector3(0,0.53,0.85))
	cutting.limb([Vector3.ZERO,mid],0.007,0.001,vein)
	for i in [1,3]: cutting.limb([mid * 0.46,edge[i]],0.003,0.0007,vein)
	_leaf = _finish(cutting,self)
	var crumb := _start()
	crumb.ball(Vector3(0.064,0.041,0),Vector3(0.14,0.104,0.065),Color("af7137").srgb_to_linear(),Basis(Vector3.BACK,0.4),9)
	crumb.ball(Vector3(0.136,0.119,0.01),Vector3(0.062,0.056,0.048),Color("ca985d").srgb_to_linear(),Basis(),8)
	_ration = _finish(crumb,self)

func update(caste: String, load_type: String, layer: int, dt: float, moving: float, pulse: float) -> void:
	var camera := get_parent() as Camera3D
	var view := camera.get_viewport().get_visible_rect().size
	var ratio := view.x / maxf(1.0,view.y)
	var half_height := tan(deg_to_rad(camera.fov) * 0.5)
	if camera.keep_aspect == Camera3D.KEEP_WIDTH: half_height /= ratio
	# Keep the whole arc beyond the near plane, including on entering a tunnel.
	var depth := maxf(camera.near * 1.65,TinyShapes.caste_scale(_kind,caste) * 0.156)
	position = Vector3.FORWARD * depth
	scale = Vector3.ONE * depth * half_height
	if layer != _layer:
		_layer = layer
		for part in _parts: part.layers = layer
	_clock += dt * (1.0 + moving * 0.85)
	var bob := moving * sin(_clock * 6.3) * 0.015
	for i in 2:
		var side := 2.0 * i - 1.0
		var sweep := sin(_clock * (2.72 + 0.34 * i) + 1.5 * i) + 0.34 * sin(_clock * 4.7)
		_arms[i].position = Vector3(side * ratio * 0.826,-0.842 + bob + 0.018 * sweep,0)
		_tips[i].rotation.z = side * sweep * 0.27
		_tips[i].rotation.x = 0.16 * cos(_clock * 2.4 + i)
		_jaws[i].visible = pulse > 0.01
		_jaws[i].scale = Vector3.ONE * (1.23 if caste == "soldier" else 1.0)
		_jaws[i].position = Vector3(side * (0.31 - pulse * 0.14),-1.26 + pulse * 0.19,0.05)
	_leaf.visible = load_type == "leaf"
	_ration.visible = load_type == "ration"
	_leaf.position = Vector3(0.26,-1.049 + bob,0.0)
	_leaf.rotation.z = 0.04 * sin(_clock * 3.1)
	_ration.position = _leaf.position
	show()
