class_name Bake
extends RefCounted
## Melts many plants into one mesh per kind of surface, so a whole square of forest is only a few
## things to draw. Each corner still knows which plant it belongs to: UV2 = its own numbers
## (age, damage, phase, tint), CUSTOM0 = where it stands and how tall it is.

const FORM := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
var parts: Dictionary = {}

func add(kind: String, a: Array, x: Transform3D, own: Color, at: Vector3, tall: float, tone: Color) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	if v.is_empty(): return
	if not parts.has(kind): parts[kind] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedVector2Array(), PackedColorArray(), PackedInt32Array()]
	var p: Array = parts[kind]
	var n := v.size()
	var base: int = p[0].size()
	p[0].append_array(x * v)
	p[1].append_array(Transform3D(x.basis.orthonormalized(), Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array))
	if a[Mesh.ARRAY_COLOR] != null: p[2].append_array(a[Mesh.ARRAY_COLOR])
	else:
		var c := PackedColorArray(); c.resize(n); c.fill(Color(tone.r, tone.g, tone.b)); p[2].append_array(c)
	p[3].append_array(a[Mesh.ARRAY_TEX_UV])
	var u := PackedVector2Array(); u.resize(n)
	u.fill(Vector2(roundf(own.r * 255.0) * 256.0 + roundf(own.g * 255.0), roundf(own.b * 255.0) * 256.0 + roundf(own.a * 255.0)))
	p[4].append_array(u)
	var o := PackedColorArray(); o.resize(n); o.fill(Color(at.x, at.y, at.z, tall)); p[5].append_array(o)
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var j: int = p[6].size()
	var all: PackedInt32Array = p[6]
	p[6] = null
	all.resize(j + ix.size())
	for i in ix:
		all[j] = i + base
		j += 1
	p[6] = all

var _sets: Dictionary = {}

## The heavy half of making the mesh. A helper thread can do this.
func pack() -> void:
	for kind: String in parts:
		var p: Array = parts[kind]
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = p[0]; a[Mesh.ARRAY_NORMAL] = p[1]; a[Mesh.ARRAY_COLOR] = p[2]; a[Mesh.ARRAY_TEX_UV] = p[3]; a[Mesh.ARRAY_TEX_UV2] = p[4]
		a[Mesh.ARRAY_CUSTOM0] = p[5].to_byte_array().to_float32_array(); a[Mesh.ARRAY_INDEX] = p[6]
		_sets[kind] = a

func mesh(surfaces: Dictionary) -> ArrayMesh:
	if _sets.is_empty(): pack()
	var m := ArrayMesh.new()
	for kind: String in _sets:
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _sets[kind], [], {}, FORM)
		m.surface_set_material(m.get_surface_count() - 1, surfaces[kind])
	return m

func size() -> int:
	var n := 0
	for p: Array in parts.values(): n += p[6].size() / 3
	return n
