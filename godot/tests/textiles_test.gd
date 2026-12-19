extends SceneTree

const Textiles = preload('res://atelier/textiles.gd')
const KINDS := ['linen','wool','leather','wood','iron']
var failures := 0

func _initialize() -> void:
	call_deferred('run')

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func run() -> void:
	var dyes := Color('#ac364a')
	var finishes: Array[Texture2D] = []
	var roughness: Array[float] = []
	for kind: String in KINDS:
		var material := StandardMaterial3D.new()
		material.albedo_color = dyes
		material.uv1_scale = Vector3(2,3,1)
		material.uv1_triplanar = kind == 'wool'
		Textiles.apply(material,kind)
		check(material.albedo_color==dyes and material.uv1_scale==Vector3(2,3,1),kind+' changed authored dye or UV scale')
		check(material.uv1_triplanar==(kind=='wool'),kind+' changed the caller’s projection')
		check(material.albedo_texture!=null and not finishes.has(material.albedo_texture),kind+' has no unique painted finish')
		check(material.normal_enabled and material.normal_texture!=null and material.normal_scale>0 and material.normal_scale<=.32,kind+' missing a restrained normal')
		if material.albedo_texture!=null and material.normal_texture!=null:
			for texture: Texture2D in [material.albedo_texture, material.normal_texture]:
				var img := texture.get_image()
				check(img.get_size()==Vector2i(128,128) and img.has_mipmaps(),kind+' needs small mipmapped textures')
		if kind in ['linen','wool']:
			check(material.specular_mode==BaseMaterial3D.SPECULAR_DISABLED,kind+' should not have a gloss lobe')
		check(not roughness.has(material.roughness),kind+' should have a distinct finish')
		finishes.append(material.albedo_texture)
		roughness.append(material.roughness)
	var shared := StandardMaterial3D.new()
	Textiles.apply(shared,'linen')
	check(shared.albedo_texture==finishes[0],'identical fabrics should share textures')
	Textiles.apply(shared,'wool')
	check(shared.albedo_texture==finishes[1] and not shared.detail_enabled,'reapplying replaces only the atelier map')
	var authored := StandardMaterial3D.new()
	var custom := ImageTexture.create_from_image(Image.create_empty(4,4,false,Image.FORMAT_RGB8))
	authored.albedo_texture = custom
	authored.normal_texture = custom
	authored.normal_enabled = true
	authored.normal_scale = .65
	Textiles.apply(authored,'leather')
	check(authored.albedo_texture==custom and authored.detail_enabled and authored.detail_albedo==finishes[2],'authored albedo was lost')
	check(authored.normal_texture==custom and is_equal_approx(authored.normal_scale,.65),'authored normal was lost')
	Textiles.apply(authored,'unknown')
	check(authored.detail_albedo==finishes[2],'invalid kind must do nothing')
	print('Atelier: five material presets, ',failures,' failures')
	quit(failures)
