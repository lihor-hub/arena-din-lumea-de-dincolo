extends RefCounted

const Fighter = preload('res://fighter.gd')
const EYE_WHITE := 'Feather highlights and eye white'
const EYE_INK := 'Pupils and creases'
const BROW_HAIR := ['Black walnut hair','Chestnut hair planes']
# Local coordinates of the pupil patch in voinic.glb, before reflection for the far eye.
const PUPIL := [Vector3(.149,.017,.133),Vector3(.137,.023,.150),Vector3(.125,.019,.155),
	Vector3(.128,.009,.154),Vector3(.142,.010,.143),Vector3(.139,.016,.156),Vector3(.1362,.0156,.138)]
static var _meshes: Dictionary = {}

static func attach(fighter: Node3D) -> void:
	var hero := fighter as Fighter
	if not hero or hero.beast or hero.head.has_node('Expression'): return
	for candidate in hero.head.find_children('*','MeshInstance3D',true,false):
		var face := candidate as MeshInstance3D
		if not face.mesh is ArrayMesh: continue
		var source := face.mesh as ArrayMesh
		if not _has_eyes(source): continue
		if not _meshes.has(source): _meshes[source] = _make_face(source)
		# Cosmetic overrides are per instance; keep their original surface indices.
		var overrides: Array[Material] = []
		for i in source.get_surface_count(): overrides.append(face.get_surface_override_material(i))
		face.mesh = _meshes[source]
		for i in overrides.size(): face.set_surface_override_material(i,overrides[i])
		var driver := FaceMotion.new()
		driver.name = 'Expression'
		driver.hero = hero
		driver.face = face
		hero.head.add_child(driver)
		return

static func _has_eyes(source: ArrayMesh) -> bool:
	for i in source.get_surface_count():
		var material := source.surface_get_material(i)
		if material and material.resource_name == EYE_WHITE: return true
	return false

# Seat the raised eye reliefs on the skull, then morph those same patches for expression.
static func _make_face(source: ArrayMesh) -> ArrayMesh:
	var result := ArrayMesh.new()
	result.resource_name = source.resource_name
	for label in ['Blink','Glance','SetBrow']: result.add_blend_shape(label)
	result.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	for i in source.get_surface_count():
		var material := source.surface_get_material(i)
		var label := material.resource_name if material else ''
		var arrays := source.surface_get_arrays(i)
		var original: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var neutral := original.duplicate()
		var blink := original.duplicate()
		var glance := original.duplicate()
		var brow := original.duplicate()
		for j in original.size():
			var v := original[j]
			var side := signf(v.z)
			var p := Vector3(v.x,v.y,absf(v.z))
			var eye := label in [EYE_WHITE,EYE_INK] and p.x >= .099 and p.x <= .164 and p.y >= .001 and p.y <= .029 and p.z >= .095
			var eyebrow := label in BROW_HAIR and p.x >= .067 and p.x <= .179 and p.y >= .021 and p.y <= .055 and p.z >= .081
			var socket := label == 'Russet face planes' and p.x >= .077 and p.x <= .173 and p.y >= -.006 and p.y <= .035 and p.z >= .086
			if eye or eyebrow or socket:
				var inner := smoothstep(.069,.169,p.x)
				v += Vector3(-.017*inner,0,-side*lerpf(.016,.045,inner))
				neutral[j] = v
				blink[j] = v
				glance[j] = v
				brow[j] = v
			if eye:
				var lid := .010-(p.x-.129)*.13
				blink[j] = Vector3(v.x,lerpf(lid,v.y,.055),v.z-(.009*side if label == EYE_WHITE else 0.0))
				if (label == EYE_WHITE and p.x > .130 and p.x < .143 and p.z >= .146) or (label == EYE_INK and _is_pupil(p)):
					glance[j] = v+Vector3(.006,.001,-.003*side)
			if eyebrow:
				brow[j] = v+Vector3(0,lerpf(.004,-.009,smoothstep(.080,.17,p.x)),0)
		arrays[Mesh.ARRAY_VERTEX] = neutral
		var shapes: Array[Array] = []
		for vertices in [blink,glance,brow]:
			var shape: Array = []
			shape.resize(Mesh.ARRAY_MAX)
			shape[Mesh.ARRAY_VERTEX] = vertices
			shape[Mesh.ARRAY_NORMAL] = arrays[Mesh.ARRAY_NORMAL]
			shape[Mesh.ARRAY_TANGENT] = arrays[Mesh.ARRAY_TANGENT]
			shapes.append(shape)
		result.add_surface_from_arrays(source.surface_get_primitive_type(i),arrays,shapes)
		result.surface_set_material(i,material)
		result.surface_set_name(i,source.surface_get_name(i))
	return result

static func _is_pupil(p: Vector3) -> bool:
	for vertex: Vector3 in PUPIL:
		if p.distance_squared_to(vertex)<.00000020: return true
	return false

class FaceMotion extends Node:
	var hero: Fighter
	var face: MeshInstance3D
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
		var bracing := hero.state in ['swing','guard','parried','stun','broken','cast']
		focus = move_toward(focus,1.0 if bracing else 0.0,dt*(6.0 if bracing else 2.4))
		if hero.state == 'dead': blink = maxf(blink,smoothstep(.18,.48,hero.clock))
		face.set_blend_shape_value(0,blink)
		face.set_blend_shape_value(1,(.5+.5*sin(clock*.81))*(1.0-blink)*(.87-.64*focus))
		face.set_blend_shape_value(2,focus)
