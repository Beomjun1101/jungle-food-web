extends SceneTree
## Turns the scanned plants into two light versions of each: one to see close by, one for far away.
## godot --headless --path . -s tools/build_scans.gd      writes assets/plants/scans.res
## Result: {source: [variant: [part: {kind, name, near: Mesh, far: Mesh}]]}

const CLOSE := {"dead_tree_trunk_02": 10400, "root_cluster_02": 7000, "dry_branches_medium_01": 1500}
const FAR := {"dead_tree_trunk_02": 1300, "root_cluster_02": 1000, "dry_branches_medium_01": 190, "fern_02": 230, "nettle_plant": 420, "pachira_aquatica_01": 560, "anthurium_botany_01": 330}

func _init() -> void:
	var out := {}
	for d in DirAccess.get_directories_at("res://assets/plants"):
		if not ResourceLoader.exists("res://assets/plants/%s/%s.gltf" % [d, d]): continue
		var scene: Node = (load("res://assets/plants/%s/%s.gltf" % [d, d]) as PackedScene).instantiate()
		var groups := {}
		for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			var key := str(mi.transform.origin.snapped(Vector3.ONE * 0.05))
			if not groups.has(key): groups[key] = []
			var wood: bool = CLOSE.has(d) or "bark" in mi.name
			var near := _light(mi, CLOSE.get(d, 4200), 0.03)
			var far := _light(mi, FAR.get(d, 170 if not "bark" in mi.name else 60), 9.0)
			var src := mi.mesh.surface_get_material(0) as BaseMaterial3D
			groups[key].append({"kind": "wood" if wood else "leaf", "color": src.albedo_texture.resource_path, "normal": src.normal_texture.resource_path, "near": near, "far": far})
			print("%-24s %-28s near %6d  far %5d" % [d, mi.name, _count(near), _count(far)])
		out[d] = groups.values()
		scene.free()
	var r := ScanSet.new()
	r.sets = out
	print("saved: ", error_string(ResourceSaver.save(r, "res://assets/plants/scans.res", ResourceSaver.FLAG_COMPRESS)))
	quit()

func _count(m: ArrayMesh) -> int: return m.surface_get_array_index_len(0) / 3

func _light(mi: MeshInstance3D, most: int, error: float) -> ArrayMesh:
	var a := mi.mesh.surface_get_arrays(0)
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var small: bool = a[Mesh.ARRAY_VERTEX].size() < 65536
	for l: Dictionary in RenderingServer.mesh_get_surface(mi.mesh.get_rid(), 0).get("lods", []):
		if ix.size() / 3 <= most or l.edge_length > error: break
		var b: PackedByteArray = l.index_data
		ix = PackedInt32Array()
		if small: for i in b.size() / 2: ix.append(b.decode_u16(i * 2))
		else: ix = b.to_int32_array()
	# keep only the corners still in use, turned the way the plant stands
	var at := {}
	var v := PackedVector3Array(); var n := PackedVector3Array(); var uv := PackedVector2Array(); var t := PackedFloat32Array(); var j := PackedInt32Array()
	var tan: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
	for i in ix:
		if not at.has(i):
			at[i] = v.size()
			v.append(mi.transform.basis * a[Mesh.ARRAY_VERTEX][i])
			n.append((mi.transform.basis * a[Mesh.ARRAY_NORMAL][i]).normalized())
			uv.append(a[Mesh.ARRAY_TEX_UV][i])
			var q := (mi.transform.basis * Vector3(tan[i * 4], tan[i * 4 + 1], tan[i * 4 + 2])).normalized()
			t.append_array([q.x, q.y, q.z, tan[i * 4 + 3]])
		j.append(at[i])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_TANGENT] = t; arr[Mesh.ARRAY_INDEX] = j
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
