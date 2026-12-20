extends SceneTree

# Cast House import policy (art/cast_house/tools/import_policy.py): every generated GLB imports
# without shadow meshes, keeps LODs, embeds its textures and still casts shadows.
# Regular game scenes keep Godot's shadow meshes.

const GENERATED := 'res://atelier/cast_house/generated/'
# Godot never builds shadow meshes for skinned or blend-shape meshes, so these are static parts.
const REGULAR := ['res://art/atelier/costume/wardrobe.glb', 'res://art/horezu/parish.glb', 'res://art/atelier/heads/villager.glb']

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if ok: return
	failures += 1
	push_error(label)

func _meshes(node: Node, out: Array) -> void:
	if node is MeshInstance3D:
		out.append(node)
	for child in node.get_children():
		_meshes(child, out)

func _run() -> void:
	var glbs := 0
	var textured := 0
	var surfaces := 0
	var with_lods := 0
	for name in DirAccess.get_files_at(GENERATED):
		if name.ends_with('.png'):
			_check(false, 'extracted texture in generated/: %s' % name)
		if not name.ends_with('.glb'):
			continue
		glbs += 1
		var path: String = GENERATED + name
		var cfg := ConfigFile.new()
		_check(cfg.load(path + '.import') == OK, '%s has a .glb.import' % name)
		_check(cfg.get_value('params', 'meshes/create_shadow_meshes', true) == false, '%s: create_shadow_meshes=false' % name)
		_check(cfg.get_value('params', 'meshes/generate_lods', false) == true, '%s: generate_lods=true' % name)
		_check(str(cfg.get_value('remap', 'uid', '')).begins_with('uid://'), '%s: has a UID' % name)
		_check(cfg.get_value('params', 'gltf/naming_version', 0) == 2, '%s: gltf/naming_version=2' % name)
		var scene := load(path) as PackedScene
		_check(scene != null, '%s loads' % name)
		if scene == null:
			continue
		var inst := scene.instantiate()
		var found: Array = []
		_meshes(inst, found)
		_check(not found.is_empty(), '%s has meshes' % name)
		var images := false
		for mi: MeshInstance3D in found:
			var mesh := mi.mesh as ArrayMesh
			_check(mesh != null, '%s/%s is an ArrayMesh' % [name, mi.name])
			if mesh == null:
				continue
			_check(mesh.shadow_mesh == null, '%s/%s has no shadow mesh' % [name, mi.name])
			_check(mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, '%s/%s still casts shadows' % [name, mi.name])
			for s in mesh.get_surface_count():
				surfaces += 1
				if not RenderingServer.mesh_get_surface(mesh.get_rid(), s).get('lods', []).is_empty():
					with_lods += 1
				var mat := mesh.surface_get_material(s) as BaseMaterial3D
				if mat != null and mat.albedo_texture != null:
					images = true
					_check(mat.albedo_texture.resource_path.is_empty() or mat.albedo_texture.resource_path.contains('::'),
						'%s: texture is embedded, not an extracted file' % name)
		if images:
			textured += 1
			_check(cfg.get_value('params', 'gltf/embedded_image_handling', 1) == 3, '%s: embedded_image_handling=3' % name)
		inst.free()
	_check(glbs > 0, 'Cast House catalog is present')
	_check(with_lods > surfaces / 2, 'most Cast House surfaces keep LODs (%d/%d)' % [with_lods, surfaces])
	for path in REGULAR:
		var inst := (load(path) as PackedScene).instantiate()
		var found: Array = []
		_meshes(inst, found)
		var static_meshes := 0
		var shadowed := 0
		for mi: MeshInstance3D in found:
			var mesh := mi.mesh as ArrayMesh
			if mesh == null or mesh.get_blend_shape_count() > 0:
				continue
			static_meshes += 1
			if mesh.shadow_mesh != null:
				shadowed += 1
		_check(static_meshes > 0 and shadowed == static_meshes, '%s keeps its shadow meshes (%d/%d)' % [path, shadowed, static_meshes])
		inst.free()
	print('Cast House import: %d GLBs, %d textured, %d/%d surfaces with LODs, %d failures' % [glbs, textured, with_lods, surfaces, failures])
	quit(1 if failures else 0)
