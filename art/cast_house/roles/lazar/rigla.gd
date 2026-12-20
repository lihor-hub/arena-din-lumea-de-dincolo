extends SceneTree
# Rigle de montaj pentru Lazăr: plasele vizibile ale actorului canonic din Tărâm
# și ale Fighter-ului „warden” de la stăvilar, în spațiul fiecărei articulații.
# godot --headless --path <proiect> --script res://rigla_lazar.gd -- <dosar>
const BeyondPeople = preload("res://regions/beyond/people.gd")
const Fighter = preload("res://fighter.gd")
const Stage = preload("res://regions/beyond/encounters/stage.gd")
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
		marks[key] = [t.origin.x, t.origin.y, t.origin.z, t.basis.get_scale().x]
	var f := FileAccess.open(out + "/" + name + ".json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"sockets": marks, "socket_scale": socket.global_transform.basis.get_scale().x}))
	print("Salvat ", name, " ", n)
	scene.free()

func _run() -> void:
	var actor = BeyondPeople.create_actor("Paznicul stăvilarului", {})
	root.add_child(actor)
	var rig := Fighter.new()
	root.add_child(rig)
	rig.build(false)
	Stage.dress(rig, "warden")
	rig.position.x = 3
	await process_frame
	var s := {"head": actor.head, "torso": actor.torso, "hips": actor.hips,
		"upper_l": actor.arms[0], "upper_r": actor.arms[1], "elbow_l": actor.elbows[0],
		"elbow_r": actor.elbows[1], "wrist_l": actor.wrists[0], "wrist_r": actor.wrists[1],
		"ankle_l": actor.ankles[0], "ankle_r": actor.ankles[1]}
	for key in ["head", "torso", "hips", "elbow_l", "elbow_r", "upper_l", "wrist_l"]:
		_export(actor, s[key], "beyond_" + key, s)
	var fs := {"head": rig.head, "chest": rig.chest, "upper_l": rig.arms[0], "upper_r": rig.arms[3],
		"elbow_l": rig.arms[1], "elbow_r": rig.arms[4], "ankle_l": rig.legs[2], "ankle_r": rig.legs[5]}
	for key in ["head", "chest", "elbow_l", "elbow_r", "upper_l"]:
		_export(rig, fs[key], "bout_" + key, fs)
	quit()
