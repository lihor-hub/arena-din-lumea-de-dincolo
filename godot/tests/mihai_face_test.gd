extends SceneTree

const Folk = preload('res://folk.gd')
const Legend = preload('res://legend.gd')
const Journey = preload('res://journey.gd')
const Beyond = preload('res://regions/beyond/people/actor.gd')

var failures := 0

class FlatGround:
	func surface(point: Vector3) -> Vector3:
		return point

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if ok: return
	failures += 1
	push_error(label)

func _run() -> void:
	var legend := Legend.new()
	root.add_child(legend)
	legend.build(FlatGround.new())
	var mihai := legend.mihai
	mihai.set_process(false)
	var girl := Folk.new()
	root.add_child(girl)
	girl.build('child')
	girl.set_process(false)
	var beyond := Beyond.new()
	root.add_child(beyond)
	beyond.dress('Mărioara',{})
	beyond.set_process(false)

	_check(mihai.id == 'child' and mihai.look == girl.look, 'Mihai keeps the child role and palette')
	_check(mihai.face_skin.mesh != girl.face_skin.mesh and mihai.face_skin.mesh != beyond.face_skin.mesh,
		'Mihai uses his own sculpt')
	_check(girl.face_skin.mesh != beyond.face_skin.mesh, 'Tărâm keeps Mărioara’s dedicated sculpt')
	_check(_has_plaits(girl) and _has_plaits(beyond) and not _has_plaits(mihai),
		'Both Mărioara variants mount plaits while Mihai uses the short hairstyle')
	var face := mihai.face_skin
	_check(face.find_blend_shape_by_name('Jaw') == 0, 'Folk keeps the legacy jaw index')
	var skin_tinted := false
	for i in face.mesh.get_surface_count():
		var paint := face.get_surface_override_material(i) as StandardMaterial3D
		if paint.resource_name == 'Skin':
			skin_tinted = paint.albedo_color.is_equal_approx(Color(mihai.look.skin))
	_check(skin_tinted, 'Skin tint applies to Mihai')

	var story := Journey.new()
	story.data.eve = Journey.Midsummer.STEPS.size()
	for step in 9:
		story.advance_forest(story.forest_task().get('correct',0))
	legend.restore(story)
	_check(mihai.visible and not legend.escort, 'Mihai is visible at the lake before escort')
	story.advance_forest(0)
	var slot := 'user://mihai-face-%d.json' % OS.get_process_id()
	var reloaded := Journey.new()
	_check(story.save(legend.shore,slot) and reloaded.resume(slot), 'Escort save round-trips')
	DirAccess.remove_absolute(slot)
	legend.restore(reloaded)
	legend.restore(reloaded)
	_check(legend.escort and reloaded.data.forest == 10, 'Reload resumes the escort')
	for step in 90:
		legend.follow(legend.shore + Vector3.RIGHT * .06 * step,1.0 / 60.0)
	_check(mihai.position.x > legend.shore.x + .5 and legend.stride > 0, 'Mihai follows and strides on the escort trail')

	mihai.speak(true)
	mihai.speech_open = .85
	for tick in 12: mihai._face_motion(.03)
	_check(face.get_blend_shape_value(0) > .8 and mihai.teeth.visible, 'Speech envelope opens the sculpted jaw')
	mihai.eyelids.set_blend_shape_value(0,1.0)
	await process_frame
	await process_frame
	_check(face.get_blend_shape_value(face.find_blend_shape_by_name('Blink')) > .99, 'Folk blink drives the sculpt')
	mihai.eyelids.set_blend_shape_value(0,0.0)
	for pupil in mihai.pupils: pupil.position = Vector3(.002,.001,0)
	await process_frame
	await process_frame
	_check(face.get_blend_shape_value(face.find_blend_shape_by_name('Gaze')) > .5, 'Folk pupil controls drive gaze')
	mihai.speak(false)
	for tick in 12: mihai._face_motion(.03)
	_check(is_zero_approx(face.get_blend_shape_value(0)) and not mihai.teeth.visible, 'Jaw returns to rest')

	reloaded.advance_forest(0)
	legend.restore(reloaded)
	_check(not legend.escort and mihai.position.is_equal_approx(legend.lodge), 'Mihai returns to the lodge')
	_check(mihai.face_skin == face and mihai.head.find_children('SculptedHead','MeshInstance3D',false,false).size() == 1
		and mihai.head.find_children('AtelierExpressions','Node3D',false,false).size() == 1,
		'Restore and escort retain one face and one expression driver')

	legend.free()
	girl.free()
	beyond.free()
	print('Mihai face/escort: ',failures,' failures')
	quit(int(failures > 0))

func _has_plaits(actor: Folk) -> bool:
	for part: MeshInstance3D in actor.head.find_children('*','MeshInstance3D',false,false):
		if not part.mesh: continue
		for i in part.mesh.get_surface_count():
			var paint := part.get_surface_override_material(i)
			if paint and paint.resource_name == 'PlaitTie': return true
	return false
