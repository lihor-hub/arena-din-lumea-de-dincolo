extends SceneTree
## Riglele de montaj ale Dobrei: plasele vizibile canonice ale actorului din Munți, în spațiul
## fiecărei articulații. Servesc doar la potrivirea modelelor; nu intră în catalog.
## godot --headless --path <proiect> --script res://rigla_dobra.gd -- <director>
const Glass = preload("res://regions/glass/people.gd")
var out := ""

func _initialize() -> void:
	out = OS.get_cmdline_user_args()[0]
	call_deferred("_run")

func _export(body: Node3D, socket: Node3D, name: String, sockets: Dictionary) -> void:
	var scene := Node3D.new()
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
		var tag := String(mi.name).replace("_", "-")
		var mat: Material = mi.material_override if mi.material_override else mi.mesh.surface_get_material(0)
		if mat is BaseMaterial3D: tag += "-" + (mat as BaseMaterial3D).albedo_color.to_html(false)
		elif mat: tag += "-shader"
		copy.name = "%s__%s__%d" % [owner_name, tag, n]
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
		marks[key] = [t.origin.x, t.origin.y, t.origin.z]
	var f := FileAccess.open(out + "/" + name + ".json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"sockets": marks, "scale": [socket.global_transform.basis.get_scale().x,
		socket.global_transform.basis.get_scale().y, socket.global_transform.basis.get_scale().z]}))
	print("Salvat ", name, " ", n)
	scene.free()

## Plasele cu blend-shapes (fața) se copiază fără ele, ca exportul glTF să le păstreze forma de repaus.
func _plain(mesh: Mesh) -> Mesh:
	if not (mesh is ArrayMesh) or (mesh as ArrayMesh).get_blend_shape_count() == 0: return mesh
	var copy := ArrayMesh.new()
	for i in mesh.get_surface_count():
		copy.add_surface_from_arrays(mesh.surface_get_primitive_type(i), mesh.surface_get_arrays(i))
	return copy

func _run() -> void:
	var a = Glass.create_actor("Dobra", {})
	root.add_child(a)
	a.set_process(false)
	await process_frame
	var s := {"head": a.head, "torso": a.torso, "hips": a.hips, "upper_l": a.arms[0], "upper_r": a.arms[1],
		"elbow_l": a.elbows[0], "elbow_r": a.elbows[1], "wrist_l": a.wrists[0], "wrist_r": a.wrists[1],
		"ankle_l": a.ankles[0], "ankle_r": a.ankles[1]}
	for key in ["head", "torso", "hips", "elbow_l", "elbow_r"]:
		_export(a, s[key], key, s)
	quit()
