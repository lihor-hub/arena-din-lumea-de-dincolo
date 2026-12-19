extends RefCounted

const GROOM := preload('res://art/atelier/hero/tomagroom.glb')
# Stable save IDs (not translated labels or the legacy integer hair dye).
const FACES := {'oval':'Oval', 'lat':'Lat', 'ascutit':'Ascuțit'}
const HAIR := {'suvite':'Păr în șuvițe', 'scurt':'Păr scurt', 'prins':'Păr prins'}
const BEARDS := {'scurta':'Barbă scurtă', 'deasa':'Barbă deasă', 'cioc':'Cioc', 'rasa':'Fără barbă'}
const CAP := 'Căciulă'
const FACE_SHAPES := {'lat':'ChipLat', 'ascutit':'ChipAscutit'}
const HAIR_PARTS := {'scurt':'HairCropped', 'prins':'HairTied'}
const BEARD_PARTS := {'deasa':'BeardFull', 'cioc':'BeardGoatee'}

static func apply(face: MeshInstance3D, data: Dictionary) -> MeshInstance3D:
	if face.find_blend_shape_by_name('CapOff') < 0: return null
	var shape: String = data.get('face_shape') if data.get('face_shape') in FACES else 'oval'
	var hair: String = data.get('hair_shape') if data.get('hair_shape') in HAIR else 'suvite'
	var beard: String = data.get('beard_shape') if data.get('beard_shape') in BEARDS else 'scurta'
	for id in FACE_SHAPES:
		weight(face,FACE_SHAPES[id],float(id == shape))
	weight(face,'HairOff',float(hair != 'suvite'))
	weight(face,'BeardOff',float(beard != 'scurta'))
	weight(face,'CapOff',float(data.get('cap_visible',true) == false))
	var hair_name: String = HAIR_PARTS.get(hair,'')
	var beard_name: String = BEARD_PARTS.get(beard,'')
	var kit := face.get_node_or_null('TomaGroom') as Node3D
	if not kit and (not hair_name.is_empty() or not beard_name.is_empty()):
		kit = GROOM.instantiate() as Node3D
		kit.name = 'TomaGroom'
		face.add_child(kit)
	if not kit: return null
	var beard_mesh: MeshInstance3D
	for part: MeshInstance3D in kit.find_children('*','MeshInstance3D',true,false):
		part.visible = part.name == hair_name or part.name == beard_name
		if not part.visible: continue
		_copy_dye(face,part)
		if part.name == beard_name:
			beard_mesh = part
			for id in FACE_SHAPES:
				weight(part,FACE_SHAPES[id],float(id == shape))
	return beard_mesh

static func weight(mesh: MeshInstance3D, channel: String, value: float) -> void:
	var index := mesh.find_blend_shape_by_name(channel)
	if index >= 0: mesh.set_blend_shape_value(index,value)

static func _copy_dye(face: MeshInstance3D, part: MeshInstance3D) -> void:
	for dst in part.mesh.get_surface_count():
		var name := part.mesh.surface_get_material(dst).resource_name
		for src in face.mesh.get_surface_count():
			if face.mesh.surface_get_material(src).resource_name == name:
				part.set_surface_override_material(dst,face.get_surface_override_material(src))
				break
