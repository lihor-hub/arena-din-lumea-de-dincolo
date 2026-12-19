extends RefCounted

const F = preload('res://form.gd')
const HeadFinish = preload('res://atelier/skin/finish.gd')
const Face = preload('res://expression.gd')
const COATS := ['bb1934','255aa5','15664d','823783','b55f23','248389','414160']
const COLORS := ['Rubiniu','Azur','Brad','Prună','Aramă','Peruzea','Amurg']
const STYLES := ['Voinic','Arcaș','Descântător']
const HAIR := ['Brun','Roșcat','Cărunt']
const SKIN := ['Arămiu','Deschis','Brun']
const FEATURES := {
	'Copper skin':['c58657','e6ae86','814830'], 'Warm face planes':['e4ab73','ffce98','b6784b'],
	'Russet face planes':['a35f48','c58568','562e28'], 'Black walnut hair':['302129','7b301c','878089'],
	'Chestnut hair planes':['613730','ba5c25','dcd4c8']
}
const GEAR := ['weapon','armor','charm']
const ITEMS := ['Sabie de oțel','Pieptar ferecat','Talismanul zorilor']
const COST := [25,25,25]
const BRASS := 'e5a749'

static func coat_choices(dyes: int) -> Array[int]:
	var choices: Array[int] = [0,1,2,3]
	for i in range(4,COATS.size()):
		if dyes & (1<<(i-4)): choices.append(i)
	return choices

# Use overrides rather than editing the shared imported Blender materials.
# The scabbard is part of the travel rig, never part of a hit sweep.
static func carry(hero,arm:int) -> void:
	var mount:=hero.sword.get_node_or_null('Carried') as Node3D
	if not mount:
		mount=Node3D.new()
		mount.name='Carried'
		hero.sword.add_child(mount)
	for child in mount.get_children(): child.free()
	for child in hero.sword.get_children():
		if child is MeshInstance3D and child.name!='Sword': child.visible=arm==0
	if arm==0: return
	var item:=preload('res://arsenal.gd').preview(arm)
	mount.add_child(item)
	# Belt loop holds short hafted weapons by the head; long blades slope behind the hip.
	if arm in [2,3]:
		item.rotation.z=PI
		item.position.y=.56
	elif arm==4:
		item.rotation.z=-.42
	F.taper(mount,Vector3.DOWN*.02,Vector3.UP*.075,.052,.056,'78442d')
	F.taper(mount,Vector3.UP*.06,Vector3.UP*.083,.057,.058,BRASS)

static func equip_arm(hero,data:Dictionary) -> void:
	var arm:=int(data.get('arm',0))
	preload('res://arsenal.gd').dress(hero,arm)
	if hero.sword.get_parent()==hero.chest: carry(hero,arm)
	var pommel:=hero.sword.get_node_or_null('Sunsteel') as Node3D
	if pommel: pommel.visible=bool(data.weapon) and arm==0

static func dress(hero, data: Dictionary) -> void:
	if not hero.has_meta('dressed'):
		preload('res://rig.gd').attach(hero)
		hero.set_meta('dressed',true)
	var old := hero.chest.get_node_or_null('Gear') as Node3D
	if old: old.free()
	var gear := Node3D.new()
	gear.name = 'Gear'
	hero.chest.add_child(gear)
	var color := Color(COATS[data.coat])
	hero.scarf.material_override.set_shader_parameter('cloth',color)
	for mesh in hero.find_children('*','MeshInstance3D',true,false):
		if not mesh.mesh is ArrayMesh: continue
		var is_head: bool = not hero.beast and hero.head.is_ancestor_of(mesh)
		for i in mesh.mesh.get_surface_count():
			var mat := mesh.mesh.surface_get_material(i) as StandardMaterial3D
			if not mat: continue
			var c := mat.albedo_color
			var name := mat.resource_name
			var finish := is_head and HeadFinish.FINISHES.has(name)
			var override: StandardMaterial3D
			if FEATURES.has(name):
				override = mat.duplicate()
				var key := 'hair' if 'hair' in name else 'skin'
				override.albedo_color = Color(FEATURES[name][data.get(key,0)])
			elif mesh.name == 'Sword':
				if c.b>c.r and c.b>.39:
					override = mat.duplicate()
					if data.weapon:
						override.albedo_color = Color('8be1ee') if c.b>.75 else Color('305574')
						override.emission_enabled = true
						override.emission = Color('254355')
			elif c.r>.35 and c.g<.25 and c.b<.32 and c.r>c.g*3.1:
				override = mat.duplicate()
				override.albedo_color = color * (c.r/.74)
				override.albedo_color.a = 1
			if finish:
				if not override: override = mat.duplicate()
				HeadFinish.apply(override,name)
			if override: mesh.set_surface_override_material(i,override)
	var pommel := hero.sword.get_node_or_null('Sunsteel') as Node3D
	if not pommel:
		pommel=Node3D.new()
		pommel.name='Sunsteel'
		hero.sword.add_child(pommel)
		F.taper(pommel,Vector3.UP*.092,Vector3.UP*.157,.077,.064,BRASS)
		F.round_part(pommel,Vector3.DOWN*.171,Vector3.ONE*.142,BRASS)
		F.round_part(pommel,Vector3.DOWN*.197,Vector3.ONE*.121,'83e3ff',true)
	equip_arm(hero,data)
	if data.weapon:
		F.taper(gear,Vector3(.136,.51,.22),Vector3(.25,.32,.052),.043,.038,'713424')
		F.taper(gear,Vector3(.25,.32,.052),Vector3(.163,.088,-.142),.038,.036,'713424')
		F.box(gear,Vector3(.253,.32,.052),Vector3(.065,.098,.098),BRASS).rotation.x=PI/4
		F.round_part(gear,Vector3(.285,.32,.052),Vector3.ONE*.064,'83e3ff',true)
	if data.armor:
		for i in 4:
			var h := .122+i*.08
			var r := .215+.012*i
			F.taper(gear,Vector3.UP*h,Vector3.UP*(h+.098),r,r-.009,'3b4e64')
			F.taper(gear,Vector3.UP*h,Vector3.UP*(h+.015),r+.004,r+.003,BRASS)
	if data.charm:
		for side in [-1,1]:
			F.taper(gear,Vector3(.188,.531,.142*side),Vector3(.259,.355,0),.009,.008,BRASS)
		F.box(gear,Vector3(.264,.357,0),Vector3(.034,.096,.096),BRASS).rotation.x=PI/4
		F.round_part(gear,Vector3(.294,.357,0),Vector3.ONE*.067,'62e9ff',true)
	# Style silhouettes are visible from behind on the road and in profile in the arena.
	if data.style==1:
		F.taper(gear,Vector3(-.25,.04,-.24),Vector3(-.29,.62,.18),.08,.109,'633127')
		for i in 4:
			var tip := Vector3(-.29+(i%2)*.059,.84+.046*(i%3),.22+i*.035)
			F.taper(gear,tip-Vector3(.0,.32,.18),tip,.011,.009,BRASS)
			F.taper(gear,tip-Vector3(.0,.09,.055),tip,.03,.021,'fff1c4')
	elif data.style==2:
		for i in 7:
			var a := i*TAU/7
			F.round_part(gear,Vector3(.248*cos(a),.475,.248*sin(a)),Vector3.ONE*.061,'81eade',true)
	preload('res://rig.gd').dress(hero,data)
	if not hero.beast:
		hero.scarf.visible=data.get('mantle_visible',true)!=false
		var expression := Face.customize(hero,data)
		if expression: _dye_groom(expression.face)

static func _dye_groom(face: MeshInstance3D) -> void:
	var groom := face.get_node_or_null('TomaGroom')
	if not groom: return
	var dyes := {}
	for i in face.mesh.get_surface_count():
		var name := face.mesh.surface_get_material(i).resource_name
		if FEATURES.has(name): dyes[name]=face.get_surface_override_material(i)
	for part: MeshInstance3D in groom.find_children('*','MeshInstance3D',true,false):
		for i in part.mesh.get_surface_count():
			# Blender numbers the copied materials on alternate groom meshes.
			var name := part.mesh.surface_get_material(i).resource_name.get_slice('.',0)
			if dyes.has(name): part.set_surface_override_material(i,dyes[name])
