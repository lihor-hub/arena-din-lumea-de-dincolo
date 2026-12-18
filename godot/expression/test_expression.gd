extends SceneTree

# godot --headless --path godot --script res://expression/test_expression.gd
const FaceExpressions = preload('res://expression.gd')
const Fighter = preload('res://fighter.gd')
const Folk = preload('res://folk.gd')
const Outfit = preload('res://outfit.gd')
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
		_check(mesh.mesh == original and driver.face == mesh, 'Attach uses the authored mesh and morphs')
		_check(mesh.find_blend_shape_by_name('Blink') == driver.blink_index
			and mesh.find_blend_shape_by_name('Glance') == driver.glance_index
			and mesh.find_blend_shape_by_name('SetBrow') == driver.brow_index,
			'Driver resolves each sculpted target by name')
		if DisplayServer.get_name() != 'headless':
			var deformed: Array[bool] = [false,false,false]
			for i in original.get_surface_count():
				for j in original.get_blend_shape_count():
					var targets := original.surface_get_blend_shape_arrays(i)
					for offset: Vector3 in targets[j][Mesh.ARRAY_VERTEX]:
						if offset.length_squared() > .000000001:
							deformed[j] = true
							break
			_check(deformed == [true,true,true], 'Each exported target has vertex motion')
		driver.until = 0.0
		driver._process(.05)
		_check(mesh.get_blend_shape_value(driver.blink_index) > .9, 'Eyes actually blink')
		driver._process(.23)
		_check(is_zero_approx(mesh.get_blend_shape_value(driver.blink_index)), 'Eyes reopen')
		_check(absf(mesh.get_blend_shape_value(driver.glance_index)) > .08, 'Gaze moves with open eyes')
		hero.begin('guard')
		driver._process(.17)
		_check(mesh.get_blend_shape_value(driver.brow_index) > .9, 'Brows settle into focus when guarding')
		hero.begin('dead')
		hero.clock = .60
		driver._process(.12)
		_check(is_equal_approx(mesh.get_blend_shape_value(driver.blink_index),1), 'Eyes stay closed in defeat')
		Outfit.dress(hero,{'coat':2,'hair':2,'skin':2,'style':0,'weapon':0,'armor':0,'charm':0})
		for name in ['Copper skin','Russet face planes','Black walnut hair','Chestnut hair planes']:
			var found := false
			for i in original.get_surface_count():
				if original.surface_get_material(i).resource_name != name: continue
				var material := mesh.get_surface_override_material(i) as StandardMaterial3D
				found = material != null and material.albedo_color.is_equal_approx(Color(Outfit.FEATURES[name][2]))
				break
			_check(found,name + ' still supports customization')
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
