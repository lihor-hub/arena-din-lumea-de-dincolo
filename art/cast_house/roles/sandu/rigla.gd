extends SceneTree
## Rigla de modelare: triunghiurile actorului canonic Sandu, în spațiul fiecărei articulații.
## Rulare dintr-o copie asamblată fără pachet: godot --headless --script res://rigla.gd -- rigle.json
const Region = preload("res://regions/region_space.gd")
const People = preload("res://regions/copper/people.gd")

func _initialize() -> void:
	call_deferred("_run")

func _tris(socket: Node3D, node: Node, stop: Array, out: Dictionary) -> void:
	for child in node.get_children():
		if child in stop or child.name == "CastHouseOverlay": continue
		if child is MeshInstance3D and child.is_visible_in_tree() and child.mesh:
			var xf: Transform3D = socket.global_transform.affine_inverse() * child.global_transform
			var tris := PackedFloat32Array()
			for s in child.mesh.get_surface_count():
				var arr: Array = child.mesh.surface_get_arrays(s)
				var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] else PackedInt32Array()
				if idx.is_empty():
					for i in v.size(): idx.append(i)
				for i in idx:
					var p: Vector3 = xf * v[i]
					tris.append_array([p.x, p.y, p.z])
			out[String(child.name) + "#" + str(out.size())] = Array(tris)
		if child is Node3D: _tris(socket, child, stop, out)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var region := Region.new()
	root.add_child(region)
	region.build({"bells":{"region":"copper","floor":"foundry","active":true,"events":{}}})
	var a = region.people[People.Profiles.SANDU]
	a.set_process(false)
	a.clock = 6.25
	a._process(0.0)
	var sockets := {"head":a.head,"torso":a.torso,"elbow_l":a.elbows[0],"wrist_r":a.wrists[1],"upper_r":a.arms[1]}
	var stop := [a.head, a.arms[0], a.arms[1], a.hips]
	var out := {}
	for k in sockets:
		var o := {}
		var st := stop.duplicate()
		st.erase(sockets[k])
		_tris(sockets[k], sockets[k], st if k == "torso" else [], o)
		out[k] = o
	var f := FileAccess.open(args[0], FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	print("Salvat ", args[0])
	quit()
