extends Node3D
## A cold shower is clearing. The lit nave and timber roofs stay legible in Compatibility.

const Layout = preload('res://regions/court/world/layout.gd')
const Pigment = preload('res://regions/court/world/wet_pigment.gdshader')
var roofs: Dictionary = {}

func _ready() -> void:
	# The fallback slab and paving only receive shadows; they sit centimetres apart.
	$Town/Paving.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint := ShaderMaterial.new()
	paint.shader=Pigment
	for part in $Town.get_children():
		if not part is MeshInstance3D or not part.mesh: continue
		for i in part.mesh.get_surface_count():
			var material := part.get_active_material(i) as StandardMaterial3D
			# Keep the separate forged iron and emissive window glass surfaces.
			if material and material.vertex_color_use_as_albedo and not material.emission_enabled and is_zero_approx(material.metallic):
				part.set_surface_override_material(i,paint)
	for child in get_parent().get_children():
		if child is MeshInstance3D and child.mesh is BoxMesh and is_equal_approx(child.position.y,-.15):
			child.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for name_key: String in Layout.ROOMS:
		var roof := $Town.get_node_or_null(name_key+'Roof') as Node3D
		if roof: roofs[name_key]=roof
	var floor_node := get_parent().get_parent()
	var climate := floor_node.get('environment') as Environment if floor_node else null
	if climate:
		var overcast := ProceduralSkyMaterial.new()
		overcast.sky_top_color=Color('596775')
		overcast.sky_horizon_color=Color('afb7ac')
		overcast.ground_horizon_color=overcast.sky_horizon_color
		overcast.ground_bottom_color=Color('596472')
		overcast.sun_angle_max=0.0
		climate.sky=Sky.new()
		climate.sky.sky_material=overcast
		climate.background_mode=Environment.BG_SKY
		climate.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
		climate.ambient_light_color=Color('c0cadb')
		climate.ambient_light_energy=.95
		climate.fog_light_color=overcast.sky_horizon_color
		climate.fog_density=.0095
		for child in floor_node.get_children():
			if child is DirectionalLight3D:
				child.rotation_degrees=Vector3(-29,-25,0)
				child.light_color=Color('ffdfb1')
				child.light_energy=1.12
				child.directional_shadow_max_distance=36
	if DisplayServer.get_name()=='headless': return
	for lamp in [Vector3(-16.5,2.16,-12.15), Vector3(-12.72,2.1,10.84), Vector3(14.03,2.72,5.51),
			Vector3(14.65,2.29,-10.04), Vector3(-17.56,2.18,-2.62), Vector3(1.95,2.37,19.5)]:
		var candle:=OmniLight3D.new()
		candle.position=lamp
		candle.light_color=Color('ffd39a')
		candle.light_energy=1.55
		candle.omni_range=5.6
		add_child(candle)
	for interval: Vector2 in [Vector2(1.8,11.0),Vector2(-12.55,7.2)]:
		_add_rain(interval.x,interval.y)

func _add_rain(z: float, length: float) -> void:
	var rain:=CPUParticles3D.new()
	rain.position=Vector3(.1,6.42,z)
	rain.amount=105
	rain.lifetime=1.05
	rain.preprocess=rain.lifetime
	rain.direction=Vector3(-.14,-1,.07)
	rain.spread=3.0
	rain.gravity=Vector3(0,-2.2,0)
	rain.initial_velocity_min=4.9
	rain.initial_velocity_max=5.4
	rain.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents=Vector3(3.55,.18,length)
	rain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var drops:=BoxMesh.new()
	drops.size=Vector3(.013,.18,.013)
	var film:=StandardMaterial3D.new()
	film.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	film.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	film.albedo_color=Color(.73,.82,.86,.27)
	drops.material=film
	rain.mesh=drops
	add_child(rain)

func _process(_delta: float) -> void:
	var lens:=get_viewport().get_camera_3d()
	if not lens or not lens.get_parent(): return
	var traveler:=lens.get_parent().get('hero') as Node3D
	if traveler: update_roofs(to_local(lens.global_position),to_local(traveler.global_position))

func update_roofs(camera: Vector3, traveler: Vector3) -> void:
	for name_key in roofs:
		var room: Array = Layout.ROOMS[name_key]
		var plan: Rect2 = room[0]
		# Side walls still retract the boom. A high camera in the room cuts only its roof,
		# not the silhouette of the town seen from the street.
		roofs[name_key].visible=not (camera.y>room[1]-.25 and plan.grow(.27).has_point(Vector2(traveler.x,traveler.z)))
