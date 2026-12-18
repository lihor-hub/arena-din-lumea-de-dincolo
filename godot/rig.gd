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
	if not display.bind_body(chest, legs, arms):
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


	func bind_body(chest: Node3D, legs: Array, arms: Array) -> bool:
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


	func _process(_delta: float) -> void:
		sync()


	func sync() -> void:
		for i in bones.size():
			var target := pieces[i].transform
			var segment_length := target.basis.y.length()
			target.basis = target.basis.orthonormalized()
			if bind_lengths[i] > 0.0:
				target.basis.y *= maxf(.001, segment_length) / bind_lengths[i]
			skeleton.set_bone_global_pose(bones[i], fighter_to_skeleton * target * bind_offsets[i])


	func dye(color: Color) -> void:
		for surface: int in dye_surfaces:
			var material := skin_mesh.mesh.surface_get_material(surface).duplicate() as StandardMaterial3D
			var value: float = dye_surfaces[surface]
			material.albedo_color = Color(color.r * value, color.g * value, color.b * value)
			skin_mesh.set_surface_override_material(surface, material)
