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
			var deformed := {}
			for i in original.get_surface_count():
				var targets := original.surface_get_blend_shape_arrays(i)
				for j in targets.size():
					for offset: Vector3 in targets[j][Mesh.ARRAY_VERTEX]:
						if offset.length_squared() > .000000001:
							deformed[original.get_blend_shape_name(j)] = true
							break
			for channel in ['Blink','Glance','GlanceLeft','SetBrow','JawOpen','LipRound','LipSeal',
				'ChipLat','ChipAscutit','CapOff','HairOff','BeardOff']:
				_check(deformed.has(channel), channel+' has exported vertex motion')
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
		_test_options(hero,driver)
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
	if failures == 0: print('PASS: All hero morphs, appearance options, matte tint and NPC speech')
	quit(1 if failures else 0)

func _weight(mesh: MeshInstance3D, channel: String) -> float:
	return mesh.get_blend_shape_value(mesh.find_blend_shape_by_name(channel))

func _test_options(hero: Fighter, driver: FaceExpressions.FaceMotion) -> void:
	var face := driver.face
	var secondary := Fighter.new()
	root.add_child(secondary)
	secondary.build(false)
	var other := FaceExpressions.attach(secondary)
	var opts := {'face_shape':'lat','hair_shape':'prins','beard_shape':'deasa','cap_visible':false,'hair':2}
	var unchanged := opts.duplicate()
	_check(FaceExpressions.customize(hero,opts) == driver and opts == unchanged,'Looks preserve save and driver')
	_check(_weight(face,'ChipLat') == 1 and _weight(face,'ChipAscutit') == 0 and _weight(face,'CapOff') == 1,
		'Broad face and hidden cap')
	_check(_weight(face,'HairOff') == 1 and _weight(face,'BeardOff') == 1 and driver.beard.name == 'BeardFull',
		'Replace the default groom with tied hair and full beard')
	var kit := face.get_node('TomaGroom')
	_check(kit.get_node('HairTied').visible and not kit.get_node('HairCropped').visible,'Only selected hair is visible')
	_check(not other.face.has_node('TomaGroom') and _weight(other.face,'ChipLat') == 0,
		'Appearance is instance-local')
	for material_name in ['Black walnut hair','Chestnut hair planes']:
		for i in driver.beard.mesh.get_surface_count():
			if driver.beard.mesh.surface_get_material(i).resource_name != material_name: continue
			var mat := driver.beard.get_surface_override_material(i) as StandardMaterial3D
			_check(mat != null and mat.albedo_color.is_equal_approx(Color(Outfit.FEATURES[material_name][2]))
				and mat.roughness >= .90 and mat.metallic == 0.0, material_name+' keeps its dyed matte finish on alternatives')
	hero.begin('ready')
	driver.blink_left = 0
	driver.until = 9
	driver.set_gaze(-1.0)
	driver.set_speech(.8,.6,0.0)
	driver._process(.20)
	_check(_weight(face,'GlanceLeft') == 1 and _weight(face,'Glance') == 0,'Left gaze uses the authored opposite target')
	_check(is_equal_approx(_weight(face,'JawOpen'),.8) and is_equal_approx(_weight(face,'LipRound'),.6)
		and is_equal_approx(_weight(driver.beard,'JawOpen'),.8)
		and is_equal_approx(_weight(driver.beard,'LipRound'),.6),'Jaw, lips and beard can speak together')
	driver.set_gaze(1.0)
	driver.set_speech(.8,0.0,1.0)
	driver._process(.22)
	_check(_weight(face,'GlanceLeft') == 0 and _weight(face,'Glance') == 1,'Right gaze uses the original target')
	_check(_weight(face,'LipSeal') == 1 and _weight(face,'JawOpen') == 0 and _weight(driver.beard,'JawOpen') == 0,
		'A closed viseme wins over the open jaw')
	driver.release_gaze()
	driver.set_speech(0.0,0.0,0.0)
	driver._process(.20)
	_check(_weight(face,'LipSeal') == 0,'Speech releases to rest')
	FaceExpressions.customize(hero,{'face_shape':'ascutit','hair_shape':'scurt','beard_shape':'cioc'})
	_check(_weight(face,'ChipLat') == 0 and _weight(face,'ChipAscutit') == 1 and _weight(face,'CapOff') == 0
		and kit.get_node('HairCropped').visible and not kit.get_node('HairTied').visible
		and driver.beard.name == 'BeardGoatee','Switch face and groom without replacing the mesh or module tree')
	FaceExpressions.customize(hero,{'beard_shape':'rasa'})
	_check(_weight(face,'BeardOff') == 1 and not kit.get_node('BeardGoatee').visible and driver.beard == null,'Shaven option')
	FaceExpressions.customize(hero,{'face_shape':13,'hair_shape':'invalid','beard_shape':null})
	for channel in ['ChipLat','ChipAscutit','HairOff','BeardOff','CapOff']:
		_check(_weight(face,channel) == 0,'Missing/unknown save fields default: '+channel)
	secondary.free()
