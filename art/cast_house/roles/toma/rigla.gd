extends SceneTree
# Exportă riglele de montaj pentru Toma: plasele vizibile ale actorului din Tărâm
# în spațiul fiecărei articulații folosite. Riglele nu intră în pachet.
const BeyondPeople = preload("res://regions/beyond/people.gd")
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
		copy.name = "%s__%s__%d" % [owner_name, mi.name, n]
		n += 1
		scene.add_child(copy)
		copy.transform = inv * mi.global_transform
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	doc.append_from_scene(scene, state)
	doc.write_to_filesystem(state, out + "/" + name + ".glb")
	var marks := {}
	for key in sockets:
		var t: Transform3D = inv * sockets[key].global_transform
		marks[key] = [t.origin.x, t.origin.y, t.origin.z, t.basis.get_scale().x]
	var f := FileAccess.open(out + "/" + name + ".json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"sockets": marks, "socket_scale": socket.global_transform.basis.get_scale().x}))
	print("Salvat ", name, " ", n)
	scene.free()

func _run() -> void:
	var x := 0.0
	for who in ["Toma", "Iovan", "Lazăr"]:
		var a = BeyondPeople.create_actor(who, {})
		root.add_child(a)
		a.position.x = x
		x += 3.0
		await process_frame
		var s := _sockets(a)
		var tag: String = {"Toma": "toma", "Iovan": "iovan", "Lazăr": "lazar"}[who]
		for key in (["head", "torso", "hips", "elbow_l", "elbow_r", "upper_r"] if who == "Toma" else ["torso"]):
			_export(a, s[key], tag + "_" + key, s)
	quit()
