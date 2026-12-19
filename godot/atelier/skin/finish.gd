extends RefCounted

const COMPLEXION = preload('res://art/atelier/skin/complexion.png')
const LOCKS = preload('res://art/atelier/skin/locks.png')
const WOOL = preload('res://art/atelier/skin/wool.png')

# Tile, roughness, dielectric specular, local texture frequency. Unlisted surfaces
# (especially sclera, iris and sculpted glints) keep their authored eye finishes.
const FINISHES := {
	'Copper skin':     [COMPLEXION,.96,.20,Vector3(3.2,3.2,3.2)],
	'Warm face planes':[COMPLEXION,.93,.22,Vector3(3.2,3.2,3.2)],
	'Russet face planes':[COMPLEXION,.98,.15,Vector3(3.2,3.2,3.2)],
	'Black walnut hair':[LOCKS,.96,.15,Vector3(3.0,1.8,3.0)],
	'Chestnut hair planes':[LOCKS,.91,.20,Vector3(3.0,1.8,3.0)],
	'Black sheepskin': [WOOL,1.0,.07,Vector3(4.0,4.0,4.0)],
	'Sheepskin tufts': [WOOL,1.0,.07,Vector3(4.0,4.0,4.0)],
	'Crimson hat ribbon':[WOOL,.94,.13,Vector3(5.2,5.2,5.2)],
	'Golden embroidery':[WOOL,.92,.17,Vector3(5.2,5.2,5.2)],
	'Ochre feather':   [LOCKS,.96,.16,Vector3(3.5,2.2,3.5)],
	'Feather highlights':[LOCKS,.95,.18,Vector3(3.5,2.2,3.5)],
}

static func apply(material: StandardMaterial3D, name: String) -> void:
	var recipe: Array = FINISHES[name]
	material.albedo_texture = recipe[0]
	material.roughness_texture = recipe[0]
	material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_ALPHA
	material.roughness = recipe[1]
	material.metallic = 0.0 # The gold thread is dyed fiber, not polished gold plate.
	material.metallic_specular = recipe[2]
	material.uv1_scale = recipe[3]
	# The sculpt's UV islands use different projection axes; object-space tiles
	# prevent seams while staying on the same head as it turns and morphs.
	material.uv1_triplanar = true
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
