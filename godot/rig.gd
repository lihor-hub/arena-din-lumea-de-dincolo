extends RefCounted

const BODY := preload('res://art/rig/voinic.glb')
const DISPLAY_NAME := 'TailoredBody'
const DYES := {'Coat': 1.0, 'Coat shade': .68, 'Coat highlight': 1.14}


static func attach(fighter: Node3D) -> void:
	if fighter.get('beast') or fighter.has_node(DISPLAY_NAME):
		return
	var chest := fighter.get('chest') as Node3D
	var legs: Array = fighter.get('legs')
	var arms: Array = fighter.get('arms')
	var old_torso := chest.get_node_or_null('Doublet') as Node3D
	if old_torso == null or legs.size() != 6 or arms.size() != 6:
		return

	var display := Driver.new()
	display.name = DISPLAY_NAME
	if not display.bind_body(fighter, chest, legs, arms):
		display.free()
		return
	fighter.add_child(display)
	display.sync()
	old_torso.hide()
	for piece: Node3D in legs + arms:
		piece.hide()


static func dress(fighter: Node3D, data: Dictionary) -> void:
	var display := fighter.get_node_or_null(DISPLAY_NAME) as Driver
	if display == null:
		return
	# Outfit calls this method, so resolve its palette at runtime.
	var outfit := load('res://outfit.gd') as Script
	var coats: Array = outfit.get_script_constant_map()['COATS']
	display.dye(Color(coats[clampi(int(data.get('coat', 0)), 0, coats.size() - 1)]))


class Driver extends Node3D:
	var skeleton: Skeleton3D
	var skin_mesh: MeshInstance3D
	var bones := PackedInt32Array()
	var pieces: Array[Node3D] = []
	var bind_offsets: Array[Transform3D] = []
	var bind_lengths := PackedFloat32Array()
	var fighter_to_skeleton := Transform3D.IDENTITY
	var dye_surfaces: Dictionary = {}
	var hinges: Array[Node3D] = []
	var hinge_bones := PackedInt32Array()
	var hinge_rest: Array[Basis] = []
	var supports := PackedInt32Array()
	var support_rest: Array[Basis] = []
	var shoulders: Array[Node3D] = []
	var head: Node3D
	var sword: Node3D
	var bow: Node3D
	var grip_index := -1


	func bind_body(fighter: Node3D, chest: Node3D, legs: Array, arms: Array) -> bool:
		var model := BODY.instantiate() as Node3D
		add_child(model)
		var skeletons := model.find_children('*', 'Skeleton3D', true, false)
		var meshes := model.find_children('*', 'MeshInstance3D', true, false)
		if skeletons.is_empty() or meshes.is_empty():
			return false
		skeleton = skeletons[0] as Skeleton3D
		skin_mesh = meshes[0] as MeshInstance3D
		if skin_mesh.skin == null:
			return false
		# Allow the existing defeat and attack poses to extend outside the bind AABB.
		skin_mesh.custom_aabb = AABB(Vector3(-2, -.5, -1), Vector3(4, 3, 2))

		var skeleton_to_fighter := skeleton.transform
		var ancestor := skeleton.get_parent() as Node3D
		while ancestor != self:
			skeleton_to_fighter = ancestor.transform * skeleton_to_fighter
			ancestor = ancestor.get_parent() as Node3D
		fighter_to_skeleton = skeleton_to_fighter.affine_inverse()

		if not _bind('Torso', chest, 0.0, skeleton_to_fighter):
			return false
		for name in ['Pelvis','Ribcage','NeckTop','ClavicleNear','ClavicleFar']:
			var support := skeleton.find_bone(name)
			if support < 0:
				push_warning('Missing hero skin support ' + name)
				return false
			supports.append(support)
			support_rest.append((skeleton_to_fighter*skeleton.get_bone_global_rest(support)).basis)
		for i in 2:
			var side := 'Near' if i == 0 else 'Far'
			var j := i * 3
			if not _bind('Thigh' + side, legs[j], .43, skeleton_to_fighter):
				return false
			if not _bind('Shin' + side, legs[j + 1], .43, skeleton_to_fighter):
				return false
			if not _bind('Foot' + side, legs[j + 2], 0.0, skeleton_to_fighter):
				return false
			if not _bind('Sleeve' + side, arms[j], .33, skeleton_to_fighter):
				return false
			if not _bind('Bracer' + side, arms[j + 1], .32, skeleton_to_fighter):
				return false
			if not _bind('Glove' + side, arms[j + 2], 0.0, skeleton_to_fighter):
				return false
			if not _bind_hinge('Knee' + side, legs[j], legs[j + 1], skeleton_to_fighter):
				return false
			if not _bind_hinge('Elbow' + side, arms[j], arms[j + 1], skeleton_to_fighter):
				return false
			shoulders.append(arms[j])
			if i == 0:
				grip_index = bones.size() - 1
		sword = fighter.get('sword') as Node3D
		head = fighter.get('head') as Node3D
		for i in skin_mesh.mesh.get_surface_count():
			var material := skin_mesh.mesh.surface_get_material(i) as StandardMaterial3D
			if material != null and DYES.has(material.resource_name):
				dye_surfaces[i] = DYES[material.resource_name]
		process_priority = 100
		return true


	func _bind(bone_name: String, piece: Node3D, length: float, skeleton_to_fighter: Transform3D) -> bool:
		var index := skeleton.find_bone(bone_name)
		if index < 0:
			push_warning('Missing hero skin bone ' + bone_name)
			return false
		bones.append(index)
		pieces.append(piece)
		bind_lengths.append(length)
		var orientation := (skeleton_to_fighter * skeleton.get_bone_global_rest(index)).basis
		bind_offsets.append(Transform3D(orientation, Vector3.ZERO))
		return true


	func _bind_hinge(bone_name: String, upper: Node3D, lower: Node3D,
			skeleton_to_fighter: Transform3D) -> bool:
		var index := skeleton.find_bone(bone_name)
		if index < 0:
			push_warning('Missing hero skin hinge ' + bone_name)
			return false
		hinges.append_array([upper, lower])
		hinge_bones.append(index)
		hinge_rest.append((skeleton_to_fighter * skeleton.get_bone_global_rest(index)).basis)
		return true


	func _process(_delta: float) -> void:
		sync()


	func sync() -> void:
		var fighter := get_parent()
		if bow == null:
			bow = fighter.get('bow') as Node3D
		var holding_sword := sword.get_parent() == fighter and (bow == null or not bow.visible)
		for i in bones.size():
			var target := pieces[i].transform
			var segment_length := target.basis.y.length()
			target.basis = target.basis.orthonormalized()
			if i == grip_index and holding_sword:
				target.basis = sword.basis.orthonormalized()
			if bind_lengths[i] > 0.0:
				target.basis.y *= maxf(.001, segment_length) / bind_lengths[i]
			skeleton.set_bone_global_pose(bones[i], fighter_to_skeleton * target * bind_offsets[i])
		for i in hinge_bones.size():
			var upper := hinges[i * 2].transform
			var lower := hinges[i * 2 + 1].transform
			var pivot := ((upper.origin - upper.basis.y * .5)
				+ (lower.origin + lower.basis.y * .5)) * .5
			var a := upper.basis.orthonormalized().get_rotation_quaternion()
			var b := lower.basis.orthonormalized().get_rotation_quaternion()
			var frame := Basis(a.slerp(b,.5)) * hinge_rest[i]
			skeleton.set_bone_global_pose(hinge_bones[i], fighter_to_skeleton * Transform3D(frame,pivot))
		_sync_supports(fighter)


	func _sync_supports(fighter: Node) -> void:
		var chest := pieces[0].transform
		var rotation := chest.basis.orthonormalized()
		var pelvis := Transform3D(Basis.IDENTITY,chest.origin)
		if fighter.has_meta('tailor_pelvis'):
			pelvis = fighter.get_meta('tailor_pelvis')
		else:
			pelvis.basis = Basis(Quaternion.IDENTITY.slerp(rotation.get_rotation_quaternion(),.39))
		_set_support(0,pelvis)

		var breath := float(fighter.get_meta('tailor_breath',0.0))
		var expansion := Vector3(1+.024*breath,1+.012*breath,1+.019*breath)
		var ribcage := Transform3D(rotation.scaled_local(expansion),
			chest*Vector3(0,.34+.006*breath,0))
		_set_support(1,ribcage)
		_set_support(2,chest*head.transform)
		for i in 2:
			var arm := shoulders[i].transform
			var end := arm.origin+.5*arm.basis.y
			var a := rotation.get_rotation_quaternion()
			var b := arm.basis.orthonormalized().get_rotation_quaternion()
			_set_support(3+i,Transform3D(Basis(a.slerp(b,.40)),end))


	func _set_support(i: int, pose: Transform3D) -> void:
		pose.basis *= support_rest[i]
		skeleton.set_bone_global_pose(supports[i],fighter_to_skeleton*pose)


	func dye(color: Color) -> void:
		for surface: int in dye_surfaces:
			var material := skin_mesh.mesh.surface_get_material(surface).duplicate() as StandardMaterial3D
			var value: float = dye_surfaces[surface]
			material.albedo_color = Color(color.r * value, color.g * value, color.b * value)
			skin_mesh.set_surface_override_material(surface, material)
