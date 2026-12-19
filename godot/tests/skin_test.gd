extends SceneTree

const Fighter = preload('res://fighter.gd')
const Outfit = preload('res://outfit.gd')
const Journey = preload('res://journey.gd')
const MATTE := ['Copper skin','Russet face planes','Black walnut hair','Chestnut hair planes',
	'Black sheepskin','Crimson hat ribbon','Golden embroidery','Ochre feather','Feather highlights']
const EYES := ['Ivory sclera','Hazel irises','Pupils and creases','Corneal glints']
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func _run() -> void:
	var hero := Fighter.new()
	var other := Fighter.new()
	for actor in [hero,other]:
		root.add_child(actor)
		actor.build(false)
	var face: MeshInstance3D = hero.head.find_children('*','MeshInstance3D',true,false)[0]
	var mesh := face.mesh
	var materials := {}
	for i in mesh.get_surface_count(): materials[mesh.surface_get_material(i).resource_name] = i
	var data := Journey.new().data
	data.weapon = 1
	data.armor = 1
	data.charm = 1
	for dye in 3:
		data.skin = dye
		data.hair = dye
		data.coat = dye+1
		Outfit.dress(hero,data)
		var driver := hero.head.get_node('Expression')
		_check(face.mesh == mesh and driver.get('face') == face,'Animation stays on the original mesh')
		for key in MATTE:
			var i: int = materials[key]
			var source := mesh.surface_get_material(i) as StandardMaterial3D
			var current := face.get_active_material(i) as StandardMaterial3D
			_check(current != null and current != source and current.metallic == 0.0 and current.metallic_specular <= .23
				and current.roughness >= .90 and current.vertex_color_use_as_albedo and current.uv1_triplanar
				and current.albedo_texture != null and current.roughness_texture != null,key+' is locally matte')
			if Outfit.FEATURES.has(key):
				_check(current.albedo_color.is_equal_approx(Color(Outfit.FEATURES[key][dye])),key+' preserves dye')
		for key in EYES:
			var i: int = materials[key]
			_check(face.get_active_material(i) == mesh.surface_get_material(i),key+' is untouched')
	_check(hero.sword.get_node('Sunsteel').visible and hero.chest.get_node('Gear').get_child_count() > 5,'Gear remains dressed')
	var other_face: MeshInstance3D = other.head.find_children('*','MeshInstance3D',true,false)[0]
	var skin_idx: int = materials['Copper skin']
	_check(other_face.get_surface_override_material(skin_idx) == null,'Shared imported face material is not edited')
	if failures == 0: print('PASS: matte surfaces, dye variants, eye finishes, morph binding and gear')
	quit(1 if failures else 0)
