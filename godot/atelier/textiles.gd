extends RefCounted

const FOLDER := 'res://art/atelier/textiles/'
const PRESETS := {
	'linen': Vector2(.94,.24), 'wool': Vector2(.98,.27),
	'leather': Vector2(.84,.25), 'wood': Vector2(.77,.31), 'iron': Vector2(.69,.23),
}
const APPLIED := &"_atelier_textile"
static var _textures: Dictionary = {}

## Apply once to each costume material variant. UV1 (including opt-in triplanar) is caller-owned.
## Adds neutral grain without replacing the dye, authored albedo, or sculpted normals.
static func apply(material: StandardMaterial3D, kind: String) -> void:
	if material == null or not PRESETS.has(kind):
		return
	var last: String = material.get_meta(APPLIED,'')
	var preset: Vector2 = PRESETS[kind]
	material.roughness = preset.x
	if kind in ['linen','wool']:
		material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	elif kind=='iron' and material.metallic_texture==null:
		material.metallic = maxf(material.metallic,.48)
	var finish := _texture(kind, 'color')
	if finish == null:
		return
	if material.albedo_texture == null or (last != '' and material.albedo_texture == _texture(last,'color')):
		material.albedo_texture = finish
	elif (not material.detail_enabled and material.detail_albedo == null and material.detail_normal == null) or (last != '' and material.detail_albedo == _texture(last,'color')):
		material.detail_enabled = true
		material.detail_uv_layer = BaseMaterial3D.DETAIL_UV_1
		material.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
		material.detail_albedo = finish
	var relief := _texture(kind,'normal')
	if relief != null and (material.normal_texture == null or (last != '' and material.normal_texture == _texture(last,'normal'))):
		material.normal_enabled = true
		material.normal_texture = relief
		material.normal_scale = preset.y
	material.set_meta(APPLIED,kind)

static func _texture(kind: String, surface: String) -> Texture2D:
	var file := FOLDER + kind + '_' + surface + '.png'
	if not _textures.has(file) and ResourceLoader.exists(file,'Texture2D'):
		_textures[file] = load(file) as Texture2D
	return _textures.get(file) as Texture2D
