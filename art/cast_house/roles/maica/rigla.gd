extends SceneTree
# Exportă riglele de montaj ale Maicii: plasele vizibile canonice în spațiul unei articulații.
# Riglele servesc doar la potrivire; nu intră în pachet.
const CopperPeople = preload("res://regions/copper/people.gd")
const Fighter = preload("res://fighter.gd")
const Stage = preload("res://regions/copper/encounters/stage.gd")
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
		copy.mesh = mi.mesh
		copy.name = "%s__%d" % [owner_name, n]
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
	f.store_string(JSON.stringify({"sockets": marks, "scale": socket.global_transform.basis.get_scale().x}))
	print("Salvat ", name, " ", n)
	scene.free()

func _run() -> void:
	var folk = CopperPeople.create_actor("Maica de Aramă", {})
	root.add_child(folk)
	var rig := Fighter.new()
	root.add_child(rig)
	rig.build(true)
	Stage.dress(rig, "mother")
	rig.position.x = 4
	await process_frame
	var s := {"head": folk.head, "torso": folk.torso, "hips": folk.hips, "upper_l": folk.arms[0], "upper_r": folk.arms[1],
		"elbow_l": folk.elbows[0], "elbow_r": folk.elbows[1], "wrist_l": folk.wrists[0], "wrist_r": folk.wrists[1],
		"ankle_l": folk.ankles[0], "ankle_r": folk.ankles[1]}
	for key in ["head", "torso", "hips", "elbow_l", "elbow_r"]:
		_export(folk, s[key], "copper_" + key, s)
	var fs := {"head": rig.head, "chest": rig.chest, "upper_l": rig.arms[0], "upper_r": rig.arms[3],
		"elbow_l": rig.arms[1], "elbow_r": rig.arms[4], "ankle_l": rig.legs[2], "ankle_r": rig.legs[5]}
	for key in ["head", "chest", "elbow_l", "elbow_r"]:
		_export(rig, fs[key], "bout_" + key, fs)
	quit()
