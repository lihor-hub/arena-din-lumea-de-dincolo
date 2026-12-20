extends SceneTree
# Rigle de montaj pentru Oana: plasele vizibile în spațiul articulației, la mai multe faze.
const Câmpie = preload("res://regions/copper/people.gd")
var out := ""

func _initialize() -> void:
	out = OS.get_cmdline_user_args()[0]
	call_deferred("_run")

func _sockets(a) -> Dictionary:
	return {"head": a.head, "torso": a.torso, "hips": a.hips, "upper_l": a.arms[0], "upper_r": a.arms[1],
		"elbow_l": a.elbows[0], "elbow_r": a.elbows[1], "wrist_l": a.wrists[0], "wrist_r": a.wrists[1],
		"ankle_l": a.ankles[0], "ankle_r": a.ankles[1]}

func _export(body: Node3D, socket: Node3D, name: String, sockets: Dictionary) -> void:
	var scene := Node3D.new()
	scene.name = name
	var inv := socket.global_transform.affine_inverse()
	var owners := {}
	for key in sockets: owners[sockets[key]] = key
	var n := 0
	var log := []
	for mi in body.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree() or mi.mesh == null: continue
		var owner_name := "body"
		var p: Node = mi.get_parent()
		while p and p != body:
			if owners.has(p):
				owner_name = owners[p]; break
			p = p.get_parent()
		var copy := MeshInstance3D.new()
		copy.mesh = mi.mesh
		if mi.mesh is ArrayMesh and mi.mesh.get_blend_shape_count() > 0:
			var flat := ArrayMesh.new()
			for i in mi.mesh.get_surface_count():
				flat.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mi.mesh.surface_get_arrays(i))
			copy.mesh = flat
		copy.name = "%s__%s__%d" % [owner_name, mi.name, n]
		n += 1
		scene.add_child(copy)
		copy.transform = inv * mi.global_transform
		var box: AABB = copy.transform * mi.mesh.get_aabb()
		log.append([copy.name, [box.position.x, box.position.y, box.position.z], [box.end.x, box.end.y, box.end.z]])
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	doc.append_from_scene(scene, state)
	doc.write_to_filesystem(state, out + "/" + name + ".glb")
	var marks := {}
	for key in sockets:
		var t: Transform3D = inv * sockets[key].global_transform
		marks[key] = [t.origin.x, t.origin.y, t.origin.z]
	var f := FileAccess.open(out + "/" + name + ".json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"sockets": marks, "meshes": log}, "  "))
	print("Salvat ", name, " ", n)
	scene.free()

func _run() -> void:
	var a = Câmpie.create_actor("Oana din stuf", {})
	root.add_child(a)
	a.set_process(false)
	await process_frame
	print("ID ", a.id, " stoop ", a.look.get("stoop"), " head.scale ", a.head.scale, " body.scale ", a.body.scale)
	var s := _sockets(a)
	for key in ["head", "torso", "hips", "upper_l", "upper_r"]:
		_export(a, s[key], "repaus_" + key, s)
	# Faza de lucru: ridicarea cănii, apoi vorbirea apropiată.
	a.clock = 0.0
	var best := 0.0
	var at := 0.0
	for i in 1800:
		a._process(1.0/120.0)
		if a.work_weight > best:
			best = a.work_weight; at = a.clock
	a.clock = at - 1.0/120.0
	a._process(1.0/120.0)
	print("lucru ", a.work_weight)
	_export(a, s["torso"], "lucru_torso", s)
	_export(a, s["head"], "lucru_head", s)
	a.listen_to(a.eye_position() + Vector3(.6, .2, 1.4))
	a.speak(true)
	a.near = true
	for i in 240: a._process(1.0/120.0)
	_export(a, s["torso"], "vorba_torso", s)
	quit()
