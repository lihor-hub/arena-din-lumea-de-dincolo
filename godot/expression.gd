extends RefCounted

const Fighter = preload('res://fighter.gd')
const TARGETS := ['Blink','Glance','SetBrow']

static func attach(fighter: Node3D) -> void:
	var hero := fighter as Fighter
	if not hero or hero.beast or hero.head.has_node('Expression'): return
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
		hero.head.add_child(driver)
		return

class FaceMotion extends Node:
	var hero: Fighter
	var face: MeshInstance3D
	var blink_index: int
	var glance_index: int
	var brow_index: int
	var clock := 0.0
	var until := 1.6
	var blink_left := 0.0
	var focus := 0.0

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
		var gaze := sin(clock*.81)*(1.0-blink)*(.68-(.68 if aiming else .49)*focus)
		face.set_blend_shape_value(blink_index,blink)
		face.set_blend_shape_value(glance_index,gaze)
		face.set_blend_shape_value(brow_index,focus)
