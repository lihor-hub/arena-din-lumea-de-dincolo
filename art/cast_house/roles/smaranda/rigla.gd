extends SceneTree
# Rigle de montaj pentru Smaranda: plasele vizibile ale actorului canonic din Tărâm,
# exportate în spațiul fiecărei articulații. Nu intră în pachet, servesc la eșantionare.
# godot --headless --path <proiect> --script res://rigla_smaranda.gd -- <dosar>
const BeyondPeople = preload("res://regions/beyond/people.gd")
var out := ""

func _initialize() -> void:
	out = OS.get_cmdline_user_args()[0]
	call_deferred("_run")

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
		copy.mesh = _plain(mi.mesh)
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

# Copie simplă a fiecărei plase: fața își pierde blend-shapes (forma de repaus),
# iar plasele primitive devin ArrayMesh, ca exportul glTF să nu le sară.
func _plain(mesh: Mesh) -> Mesh:
	var plain := ArrayMesh.new()
	for i in mesh.get_surface_count():
		plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(i))
	return plain

func _run() -> void:
	var actor = BeyondPeople.create_actor("Smaranda", {})
	root.add_child(actor)
	actor.set_process(false)
	await process_frame
	var s := {"head": actor.head, "torso": actor.torso, "hips": actor.hips,
		"upper_l": actor.arms[0], "upper_r": actor.arms[1], "elbow_l": actor.elbows[0],
		"elbow_r": actor.elbows[1], "wrist_l": actor.wrists[0], "wrist_r": actor.wrists[1],
		"ankle_l": actor.ankles[0], "ankle_r": actor.ankles[1]}
	for key in ["head", "torso", "hips", "elbow_l", "elbow_r", "upper_l", "upper_r"]:
		_export(actor, s[key], "beyond_" + key, s)
	quit()
