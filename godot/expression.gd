extends RefCounted

const Fighter = preload('res://fighter.gd')
const Appearance = preload('res://hero_face/appearance.gd')
const TARGETS := ['Blink','Glance','SetBrow']

static func attach(fighter: Node3D) -> FaceMotion:
	var hero := fighter as Fighter
	if not hero or hero.beast: return null
	var existing := hero.head.get_node_or_null('Expression') as FaceMotion
	if existing: return existing
	for candidate in hero.head.find_children('*','MeshInstance3D',true,false):
		var face := candidate as MeshInstance3D
		var blink := face.find_blend_shape_by_name(TARGETS[0])
		var glance := face.find_blend_shape_by_name(TARGETS[1])
		var brow := face.find_blend_shape_by_name(TARGETS[2])
		if mini(blink,mini(glance,brow)) < 0: continue
		var driver := FaceMotion.new()
		driver.name = 'Expression'
		driver.hero = hero
		driver.face = face
		driver.blink_index = blink
		driver.glance_index = glance
		driver.brow_index = brow
		driver.left_index = face.find_blend_shape_by_name('GlanceLeft')
		driver.jaw_index = face.find_blend_shape_by_name('JawOpen')
		driver.round_index = face.find_blend_shape_by_name('LipRound')
		driver.seal_index = face.find_blend_shape_by_name('LipSeal')
		hero.head.add_child(driver)
		return driver
	return null

# Safe on already-dressed actors and does not modify the source save dictionary.
static func customize(fighter: Node3D, data: Dictionary) -> FaceMotion:
	var driver := attach(fighter)
	if driver:
		driver.beard = Appearance.apply(driver.face,data)
		driver.beard_jaw = driver.beard.find_blend_shape_by_name('JawOpen') if driver.beard else -1
		driver.beard_round = driver.beard.find_blend_shape_by_name('LipRound') if driver.beard else -1
		driver._pose_beard()
	return driver

class FaceMotion extends Node:
	var hero: Fighter
	var face: MeshInstance3D
	var blink_index: int
	var glance_index: int
	var brow_index: int
	var left_index: int
	var jaw_index: int
	var round_index: int
	var seal_index: int
	var beard: MeshInstance3D
	var beard_jaw := -1
	var beard_round := -1
	var speech := Vector3.ZERO
	var speech_target := Vector3.ZERO
	var gaze_override := false
	var gaze_target := 0.0
	var gaze_offset := 0.0
	var clock := 0.0
	var until := 1.6
	var blink_left := 0.0
	var focus := 0.0

	# Independent speech controls for a dialogue/viseme caller; no audio ownership here.
	func set_speech(jaw: float, roundness: float, seal: float) -> void:
		speech_target = Vector3(jaw,roundness,seal).clamp(Vector3.ZERO,Vector3.ONE)

	func set_gaze(side: float) -> void:
		gaze_override = true
		gaze_target = clampf(side,-1.0,1.0)

	func release_gaze() -> void:
		gaze_override = false

	func _process(dt: float) -> void:
		clock += dt
		until -= dt
		if until <= 0.0:
			blink_left = .145
			until = randf_range(2.5,5.6)
		blink_left = maxf(0.0,blink_left-dt)
		var blink := smoothstep(.145,.101,blink_left)*smoothstep(0.0,.078,blink_left)
		var aiming := hero.state == 'draw'
		var bracing := aiming or hero.state in ['swing','guard','parried','stun','broken','cast']
		focus = move_toward(focus,1.0 if bracing else 0.0,dt*(6.0 if bracing else 2.4))
		if hero.state == 'dead': blink = maxf(blink,smoothstep(.18,.48,hero.clock))
		var idle := sin(clock*.81)*(.68-(.68 if aiming else .49)*focus)
		gaze_offset = move_toward(gaze_offset,gaze_target if gaze_override else idle,dt*11.0)
		var gaze := gaze_offset*(1.0-blink)
		face.set_blend_shape_value(blink_index,blink)
		face.set_blend_shape_value(glance_index,maxf(gaze,0.0) if left_index >= 0 else gaze)
		if left_index >= 0: face.set_blend_shape_value(left_index,maxf(-gaze,0.0))
		face.set_blend_shape_value(brow_index,focus)
		var next := speech_target if hero.state != 'dead' else Vector3.ZERO
		next.x *= 1.0-next.z
		next = speech.move_toward(next,dt*12.0)
		if next != speech:
			speech = next
			if jaw_index >= 0: face.set_blend_shape_value(jaw_index,speech.x)
			if round_index >= 0: face.set_blend_shape_value(round_index,speech.y)
			if seal_index >= 0: face.set_blend_shape_value(seal_index,speech.z)
			_pose_beard()

	func _pose_beard() -> void:
		if beard_jaw >= 0: beard.set_blend_shape_value(beard_jaw,speech.x)
		if beard_round >= 0: beard.set_blend_shape_value(beard_round,speech.y)
