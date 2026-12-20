extends SceneTree
## Rigla de montaj pentru Sima din Tărâm: plasele vizibile ale actorului canonic
## (`beyond/Sima`, bază `market`), exportate în spațiul local al articulațiilor folosite.
## Numai pentru potrivire; nimic din rigla nu intră în GLB-urile pachetului.
## godot --headless --path godot --script res://tests/sima_rigla.gd -- DOSAR
const Actor = preload("res://regions/beyond/people/actor.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	var actor = Actor.new()
	actor.dress("Sima", {})
	root.add_child(actor)
	actor.set_process(false)
	await process_frame
	var sockets := {"head": actor.head, "torso": actor.torso, "hips": actor.hips,
		"upper_l": actor.arms[0], "upper_r": actor.arms[1], "wrist_r": actor.wrists[1]}
	var marks := {}
	for key in sockets:
		var socket: Node3D = sockets[key]
		var inverse := socket.global_transform.affine_inverse()
		var scene := Node3D.new()
		scene.name = key
		var count := 0
		for mesh in actor.find_children("*", "MeshInstance3D", true, false):
			if not mesh.is_visible_in_tree() or mesh.mesh == null: continue
			var copy := MeshInstance3D.new()
			copy.mesh = _plain(mesh.mesh)
			copy.name = "%s__%s__%d" % [_owner(mesh, sockets), mesh.name, count]
			count += 1
			scene.add_child(copy)
			copy.transform = inverse * mesh.global_transform
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		doc.append_from_scene(scene, state)
		doc.write_to_filesystem(state, out.path_join(key + ".glb"))
		scene.free()
		var t := socket.global_transform
		marks[key] = {"origin": [t.origin.x, t.origin.y, t.origin.z], "scale": [t.basis.get_scale().x, t.basis.get_scale().y, t.basis.get_scale().z]}
	var file := FileAccess.open(out.path_join("articulatii.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(marks, "  "))
	file.close()
	print("Salvat ", out)
	quit()

func _plain(source: Mesh) -> Mesh:
	# Plasele cu blend shapes se copiază în poza de repaus, fără forme, pentru export.
	if not source is ArrayMesh or source.get_blend_shape_count() == 0: return source
	var plain := ArrayMesh.new()
	for s in source.get_surface_count():
		plain.add_surface_from_arrays(source.surface_get_primitive_type(s), source.surface_get_arrays(s))
		plain.surface_set_material(s, source.surface_get_material(s))
	return plain

func _owner(mesh: Node, sockets: Dictionary) -> String:
	var node := mesh.get_parent()
	while node:
		for key in sockets:
			if sockets[key] == node: return key
		node = node.get_parent()
	return "corp"
