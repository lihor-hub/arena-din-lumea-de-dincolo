extends SceneTree

# godot --headless --path godot --script res://expression/test_expression.gd
const FaceExpressions = preload('res://expression.gd')
const Fighter = preload('res://fighter.gd')
const Folk = preload('res://folk.gd')
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if ok: return
	failures += 1
	push_error(label)

func _run() -> void:
	var hero := Fighter.new()
	root.add_child(hero)
	hero.build(false)
	var mesh := hero.head.find_children('*','MeshInstance3D',true,false)[0] as MeshInstance3D
	var original := mesh.mesh as ArrayMesh
	var dye := StandardMaterial3D.new()
	dye.albedo_color = Color('b47856')
	mesh.set_surface_override_material(0,dye)
	var before := hero.head.transform
	FaceExpressions.attach(hero)
	FaceExpressions.attach(hero)
	var driver := hero.head.get_node_or_null('Expression') as FaceExpressions.FaceMotion
	_check(driver != null and hero.head.get_child_count() == 2,'One driver per hero')
	_check(mesh.get_surface_override_material(0) == dye and mesh.mesh.get_surface_count() == original.get_surface_count(), 'Cosmetic overrides and slots survive')
	_check(hero.head.transform == before,'Attach leaves the rig unchanged')
	if driver:
		var deformed: Array[bool] = [false,false,false]
		var has_renderer := DisplayServer.get_name() != 'headless'
		var moved := 0
		var vertices := 0
		for i in original.get_surface_count():
			var source := original.surface_get_arrays(i)
			var base := mesh.mesh.surface_get_arrays(i)
			var original_points: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
			var new_points: PackedVector3Array = base[Mesh.ARRAY_VERTEX]
			_check(original_points.size() == new_points.size() and source[Mesh.ARRAY_INDEX] == base[Mesh.ARRAY_INDEX], 'Original mesh topology is unchanged')
			for j in original_points.size():
				if original_points[j].distance_squared_to(new_points[j]) > .00000001: moved += 1
			vertices += original_points.size()
			# The headless dummy renderer cannot read blend-shape buffers back.
			if has_renderer:
				var targets: Array = mesh.mesh.surface_get_blend_shape_arrays(i)
				for j in targets.size():
					deformed[j] = deformed[j] or targets[j][Mesh.ARRAY_VERTEX] != base[Mesh.ARRAY_VERTEX]
		_check(moved > 0 and moved < vertices*.14, 'Only the raised eye area is adjusted in the neutral face')
		_check(not has_renderer or deformed == [true,true,true], 'Blink, glance and brow targets deform the imported mesh')
		driver.until = 0.0
		driver._process(.05)
		_check(mesh.get_blend_shape_value(0) > .9,'Eyes actually blink')
		hero.begin('guard')
		driver._process(.17)
		_check(mesh.get_blend_shape_value(2) > .9,'Eyes settle into focus when guarding')
	hero.free()
	for id in Folk.LOOKS:
		var actor := Folk.new()
		root.add_child(actor)
		actor.build(id)
		var rest := actor.opening.scale.y
		actor.speak(true)
		var peaked := false
		for j in 35:
			actor._process(.02)
			peaked = peaked or actor.opening.scale.y > rest+.012
		_check(peaked,'%s opens mouth while speaking' % id)
		actor.speak(false)
		actor._process(.24)
		_check(is_zero_approx(actor.voice) and is_equal_approx(actor.opening.scale.y,.008),'Speech fades to rest')
		actor.free()
	if failures == 0: print('PASS: Hero geometry, cosmetic overrides, face morphs and every NPC speaking')
	quit(1 if failures else 0)
