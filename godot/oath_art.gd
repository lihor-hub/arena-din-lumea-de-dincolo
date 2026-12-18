extends Node3D

# Fier și sânge: atmospheric magical story consequences on the Oath Oak (roots)
# and Clay Well (well). Mounted under ground.woods; call build(ground) once,
# then restore(d: Dictionary) idempotently on every quest/state transition.

const Journey = preload('res://journey.gd')
const SAP_SHADER = preload('res://oath_art/sap.gdshader')
const TRACERY_SHADER = preload('res://oath_art/tracery.gdshader')
const WELL_SHADER = preload('res://oath_art/well_vision.gdshader')
const APPARITION_SHADER = preload('res://oath_art/apparition.gdshader')

# Oak plaque front sits at local (0, 1.23, -5.734) under woodland_art's layout transform.
const WOUND_POS := Vector3(0.0, 1.24, -5.71)
const WELL_CENTER := Vector3(0.0, 0.0, -5.51)
const RIPPLE_PERIOD := 2.4

var _built := false
var _clock := 0.0
var _pledge_style := -1

var _oak_root: Node3D
var _wound: Node3D
var _wound_light: OmniLight3D
var _sap_drops: Array[MeshInstance3D] = []
var _wound_motes: Array[MeshInstance3D] = []

var _sealed: Node3D
var _tracery_mat: ShaderMaterial
var _wisp_core_mat: StandardMaterial3D
var _wisp_halo_mat: StandardMaterial3D
var _seal_light: OmniLight3D
var _crown_light: OmniLight3D
var _wisps: Array[Node3D] = []

var _well_root: Node3D
var _well_vision: Node3D
var _bell_pivot: Node3D
var _bell_clapper: MeshInstance3D
var _well_light: OmniLight3D
var _well_motes: Array[MeshInstance3D] = []


func build(ground) -> void:
	if _built:
		return
	_built = true
	name = 'OathArt'

	_oak_root = Node3D.new()
	_oak_root.name = 'OathOak'
	_oak_root.position = ground.surface(Journey.SITES.roots)
	add_child(_oak_root)

	_build_wound()
	_build_sealed()

	_well_root = Node3D.new()
	_well_root.name = 'WellVision'
	_well_root.position = ground.surface(Journey.SITES.well)
	add_child(_well_root)

	_build_well_apparition()

	_wound.visible = false
	_sealed.visible = false
	_well_vision.visible = false


func restore(d: Dictionary) -> void:
	if not _built:
		return
	var forest: int = int(d.get('forest', 0))
	var oath: int = int(d.get('oath', 0))
	var pledges = d.get('pledges', [])
	var brothers: bool = pledges is Array and pledges.size() > 1 and int(pledges[1]) == 1

	var show_sealed := oath >= 9
	var show_wound := forest >= 11 and not show_sealed
	var show_well := oath == 6

	_wound.visible = show_wound
	_sealed.visible = show_sealed
	_well_vision.visible = show_well

	if show_sealed:
		_apply_pledge_palette(1 if brothers else 0)


func _apply_pledge_palette(style: int) -> void:
	if _pledge_style == style:
		return
	_pledge_style = style
	if style == 1:
		# Brothers' blood reconciled (Fârtatul & Nefârtatul): rich cool moon-blue
		_tracery_mat.set_shader_parameter('core_color', Color('55dcff'))
		_tracery_mat.set_shader_parameter('rim_color', Color('185cff'))
		_wisp_core_mat.albedo_color = Color('96ecff')
		_wisp_halo_mat.albedo_color = Color(0.16, 0.56, 1.0, 0.42)
		_seal_light.light_color = Color('3ba8ff')
		_crown_light.light_color = Color('5ad4ff')
	else:
		# Hero's blood binds the forest: rich warm living amber-gold
		_tracery_mat.set_shader_parameter('core_color', Color('ffc23a'))
		_tracery_mat.set_shader_parameter('rim_color', Color('e8520c'))
		_wisp_core_mat.albedo_color = Color('ffd262')
		_wisp_halo_mat.albedo_color = Color(1.0, 0.46, 0.08, 0.42)
		_seal_light.light_color = Color('ff9428')
		_crown_light.light_color = Color('ffba46')


# Sample a point clinging smoothly to the oak's curved trunk surface (matching woodland_art._oak).
static func _trunk_surface(y: float, angle: float, radial_pad := 0.045) -> Vector3:
	# Trunk spine segments after woodland_art's (1,1,0.67) + (0,0,-2.5273) layout:
	# (0.00, 0.04, -6.42) r=(1.06, 0.71) -> (-0.11, 1.53, -6.49) r=(0.89, 0.60)
	# -> (0.23, 3.35, -6.36) r=(0.66, 0.44) -> (-0.23, 4.99, -6.43) r=(0.42, 0.28)
	var cx: float
	var cz: float
	var rx: float
	var rz: float
	if y <= 1.53:
		var t := clampf((y - 0.04) / 1.49, 0.0, 1.0)
		cx = lerpf(0.0, -0.11, t)
		cz = lerpf(-6.42, -6.49, t)
		rx = lerpf(1.04, 0.87, t) + radial_pad
		rz = lerpf(0.73, 0.63, t) + radial_pad
	elif y <= 3.35:
		var t := clampf((y - 1.53) / 1.82, 0.0, 1.0)
		cx = lerpf(-0.11, 0.23, t)
		cz = lerpf(-6.49, -6.36, t)
		rx = lerpf(0.87, 0.67, t) + radial_pad
		rz = lerpf(0.63, 0.49, t) + radial_pad
	else:
		var t := clampf((y - 3.35) / 1.64, 0.0, 1.0)
		cx = lerpf(0.23, -0.23, t)
		cz = lerpf(-6.36, -6.43, t)
		rx = lerpf(0.67, 0.45, t) + radial_pad
		rz = lerpf(0.49, 0.34, t) + radial_pad
	var p := Vector3(cx + sin(angle) * rx, y, cz + cos(angle) * rz)
	# Keep clear of the front carved plaque box (x in [-0.33, 0.33], y in [0.80, 1.66], front z=-5.734)
	if absf(p.x) < 0.34 and y >= 0.78 and y <= 1.68 and cos(angle) > 0.3:
		p.z = maxf(p.z, -5.71 + radial_pad * 0.45)
	return p


func _build_wound() -> void:
	_wound = Node3D.new()
	_wound.name = 'BleedingWound'
	_oak_root.add_child(_wound)

	var hole_mat := _mat(Color('0b0405'), 0.96)
	var stain_mat := _mat(Color('2d0c0e'), 0.82)
	var bark_mat := _mat(Color('381f1a'), 0.94)

	var sap_mat := ShaderMaterial.new()
	sap_mat.shader = SAP_SHADER
	sap_mat.set_shader_parameter('is_pool', 0.0)

	var pool_mat := ShaderMaterial.new()
	pool_mat.shader = SAP_SHADER
	pool_mat.set_shader_parameter('is_pool', 1.0)
	pool_mat.set_shader_parameter('flow_speed', 0.22)

	# Darkened wet sap stain seared into the plaque around the missing nail wound
	var stain := CylinderMesh.new()
	stain.top_radius = 0.165
	stain.bottom_radius = 0.165
	stain.height = 0.012
	stain.radial_segments = 12
	var st_node := _put(_wound, stain, stain_mat, WOUND_POS + Vector3(0.0, -0.02, -0.008), Vector3(PI * 0.5, 0.0, 0.0), false)
	st_node.scale = Vector3(0.95, 1.0, 1.28)

	# Deep jagged cavity where the palm-sized iron nail was wrenched out
	var hole := CylinderMesh.new()
	hole.top_radius = 0.062
	hole.bottom_radius = 0.044
	hole.height = 0.055
	hole.radial_segments = 8
	_put(_wound, hole, hole_mat, WOUND_POS + Vector3(0.0, 0.0, 0.004), Vector3(PI * 0.5, 0.0, 0.0), false)

	# Irregular torn bark splinters curled back from the wrenched nail socket
	var shard_specs := [
		[0.4, 0.09, 0.036, 0.11],
		[1.3, 0.085, 0.032, 0.09],
		[2.25, 0.095, 0.038, 0.12],
		[3.15, 0.088, 0.030, 0.095],
		[4.2, 0.092, 0.035, 0.115],
		[5.4, 0.084, 0.028, 0.085],
	]
	for sp in shard_specs:
		var a: float = sp[0]
		var box := BoxMesh.new()
		box.size = Vector3(sp[2], sp[3], 0.024)
		var pos := WOUND_POS + Vector3(cos(a) * sp[1], sin(a) * sp[1], 0.010)
		_put(_wound, box, bark_mat, pos, Vector3(0.26 * sin(a), -0.26 * cos(a), a + PI * 0.5), false)

	# Glossy welling crimson sap overflowing the torn cavity lip
	var welling := SphereMesh.new()
	welling.radius = 0.072
	welling.height = 0.12
	welling.radial_segments = 10
	welling.rings = 6
	var w_node := _put(_wound, welling, sap_mat, WOUND_POS + Vector3(0.0, -0.028, 0.018), Vector3.ZERO, false)
	w_node.scale = Vector3(1.12, 0.92, 0.42)

	# Organic pulsing crimson sap rivulets clinging tightly to the plaque & curved bark down to the roots
	var rivulet_defs := [
		# [start_angle_offset, end_angle, wobble_amp, base_radius]
		[0.00, 0.03, 0.04, 0.032],
		[-0.08, -0.26, 0.05, 0.022],
		[0.08, 0.28, -0.05, 0.022],
		[-0.14, -0.52, 0.06, 0.016],
		[0.14, 0.50, -0.06, 0.016],
	]
	for r_idx in rivulet_defs.size():
		var rd: Array = rivulet_defs[r_idx]
		var steps := 9
		var pts: Array[Vector3] = []
		for s in steps + 1:
			var t := float(s) / float(steps)
			var y := lerpf(WOUND_POS.y - 0.03, 0.06, t)
			var ang := lerpf(float(rd[0]), float(rd[1]), pow(t, 1.15)) + sin(t * PI * 2.5) * float(rd[2])
			var p := _trunk_surface(y, ang, 0.035 if y > 0.75 else 0.055)
			if s == 0:
				p = WOUND_POS + Vector3(float(rd[0]) * 0.35, -0.025, 0.018)
			pts.append(p)
		for s in pts.size() - 1:
			var t0 := float(s) / float(pts.size() - 1)
			var rad := lerpf(float(rd[3]), float(rd[3]) * 0.58, t0)
			_link(_wound, pts[s], pts[s + 1], rad, sap_mat)

	# Glossy crimson sap pool gathered between the front roots (well inside root footprint)
	var pool := PlaneMesh.new()
	pool.size = Vector2(1.48, 0.92)
	_put(_wound, pool, pool_mat, Vector3(0.0, 0.055, -5.42), Vector3.ZERO, false)

	# Animated crimson sap droplets falling from the wound lip down into the root pool
	var drop_mesh := SphereMesh.new()
	drop_mesh.radius = 0.026
	drop_mesh.height = 0.075
	drop_mesh.radial_segments = 8
	drop_mesh.rings = 5
	for i in 4:
		var d := _put(_wound, drop_mesh, sap_mat, WOUND_POS + Vector3(0.0, -0.1, 0.04), Vector3.ZERO, false)
		_sap_drops.append(d)

	# Rising crimson spores/mist around the bleeding oak
	var mote_mesh := SphereMesh.new()
	mote_mesh.radius = 0.026
	mote_mesh.height = 0.052
	mote_mesh.radial_segments = 6
	mote_mesh.rings = 4
	var mote_mat := StandardMaterial3D.new()
	mote_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mote_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mote_mat.albedo_color = Color(0.92, 0.14, 0.12, 0.62)
	for i in 8:
		_wound_motes.append(_put(_wound, mote_mesh, mote_mat, WOUND_POS, Vector3.ZERO, false))

	# Pulsing crimson wound glow illuminating bark & moss
	_wound_light = OmniLight3D.new()
	_wound_light.position = Vector3(0.0, 1.16, -5.02)
	_wound_light.light_color = Color('e6201a')
	_wound_light.omni_range = 4.6
	_wound_light.light_energy = 1.65
	_wound.add_child(_wound_light)


func _build_sealed() -> void:
	_sealed = Node3D.new()
	_sealed.name = 'SealedOath'
	_oak_root.add_child(_sealed)

	_tracery_mat = ShaderMaterial.new()
	_tracery_mat.shader = TRACERY_SHADER

	_wisp_core_mat = StandardMaterial3D.new()
	_wisp_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_wisp_core_mat.albedo_color = Color('ffd262')

	_wisp_halo_mat = StandardMaterial3D.new()
	_wisp_halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_wisp_halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_wisp_halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_wisp_halo_mat.albedo_color = Color(1.0, 0.46, 0.08, 0.42)

	# 1. Restored ornate hand-forged iron nail driven firmly into the oak plaque
	var iron_dark := _mat(Color('2b2a34'), 0.40, 0.85)
	var iron_bright := _mat(Color('727080'), 0.26, 0.92)
	var nail := Node3D.new()
	nail.name = 'OrnateNail'
	nail.position = WOUND_POS + Vector3(0.0, 0.0, 0.015)
	_sealed.add_child(nail)

	var collar := CylinderMesh.new()
	collar.top_radius = 0.140
	collar.bottom_radius = 0.160
	collar.height = 0.030
	collar.radial_segments = 8
	_put(nail, collar, iron_dark, Vector3(0.0, 0.0, 0.01), Vector3(PI * 0.5, 0.0, PI * 0.125), false)

	var flange := BoxMesh.new()
	flange.size = Vector3(0.044, 0.090, 0.024)
	for i in 4:
		var a := i * PI * 0.5 + PI * 0.25
		_put(nail, flange, iron_bright, Vector3(cos(a) * 0.135, sin(a) * 0.135, 0.018), Vector3(0.0, 0.0, a), false)

	var shank := BoxMesh.new()
	shank.size = Vector3(0.060, 0.060, 0.22)
	_put(nail, shank, iron_dark, Vector3(0.0, 0.0, 0.105), Vector3(0.0, 0.0, PI * 0.25), false)

	var head_base := CylinderMesh.new()
	head_base.top_radius = 0.114
	head_base.bottom_radius = 0.088
	head_base.height = 0.052
	head_base.radial_segments = 6
	_put(nail, head_base, iron_bright, Vector3(0.0, 0.0, 0.22), Vector3(PI * 0.5, 0.0, 0.0), false)

	var head_cap := CylinderMesh.new()
	head_cap.top_radius = 0.020
	head_cap.bottom_radius = 0.114
	head_cap.height = 0.048
	head_cap.radial_segments = 6
	_put(nail, head_cap, iron_bright, Vector3(0.0, 0.0, 0.268), Vector3(PI * 0.5, 0.0, 0.0), false)

	var halo := TorusMesh.new()
	halo.inner_radius = 0.168
	halo.outer_radius = 0.204
	halo.rings = 18
	halo.ring_segments = 6
	_put(nail, halo, _tracery_mat, Vector3(0.0, 0.0, 0.028), Vector3(PI * 0.5, 0.0, 0.0), false)

	# 2. Glowing carved tracery clinging tightly to the plaque, curved trunk & buttress roots
	var c := WOUND_POS + Vector3(0.0, 0.0, 0.028)
	var sigil_pts := [
		c + Vector3(0.0, 0.34, 0.0),
		c + Vector3(0.26, 0.0, 0.0),
		c + Vector3(0.0, -0.34, 0.0),
		c + Vector3(-0.26, 0.0, 0.0),
		c + Vector3(0.0, 0.34, 0.0),
	]
	for i in sigil_pts.size() - 1:
		_link(_sealed, sigil_pts[i], sigil_pts[i + 1], 0.017, _tracery_mat)

	# Upward sinuous veins wrapping snugly around the curved oak bark (zero floating sticks!)
	var upper_veins := [
		# [y_start, y_end, ang_start, ang_end, wave_amp, radius]
		[1.58, 4.15, 0.00, 0.08, 0.12, 0.020],
		[1.34, 3.85, -0.28, -0.82, -0.14, 0.018],
		[1.34, 3.85, 0.28, 0.82, 0.14, 0.018],
		[1.24, 3.25, -0.32, -1.18, 0.10, 0.015],
		[1.24, 3.25, 0.32, 1.18, -0.10, 0.015],
	]
	for vd in upper_veins:
		var steps := 10
		var pts: Array[Vector3] = []
		for s in steps + 1:
			var t := float(s) / float(steps)
			var y := lerpf(float(vd[0]), float(vd[1]), t)
			var ang := lerpf(float(vd[2]), float(vd[3]), pow(t, 0.9)) + sin(t * PI * 2.0) * float(vd[4])
			pts.append(_trunk_surface(y, ang, 0.048))
		for s in pts.size() - 1:
			var w := lerpf(float(vd[5]), float(vd[5]) * 0.55, float(s) / float(steps))
			_link(_sealed, pts[s], pts[s + 1], w, _tracery_mat)

	# Downward veins hugging the lower trunk and spreading across the mossy front roots
	var lower_veins := [
		[0.90, 0.08, 0.00, 0.00, 0.020, 0.40],
		[1.06, 0.08, -0.26, -0.52, 0.017, 0.45],
		[1.06, 0.08, 0.26, 0.52, 0.017, 0.45],
		[1.16, 0.10, -0.34, -0.96, 0.015, 0.38],
		[1.16, 0.10, 0.34, 0.96, 0.015, 0.38],
	]
	for ld in lower_veins:
		var steps := 8
		var pts: Array[Vector3] = []
		for s in steps + 1:
			var t := float(s) / float(steps)
			var y := lerpf(float(ld[0]), float(ld[1]), t)
			var ang := lerpf(float(ld[2]), float(ld[3]), t)
			var root_flare := float(ld[5]) * pow(maxf(0.0, t - 0.35) / 0.65, 1.4)
			pts.append(_trunk_surface(y, ang, 0.048 + root_flare))
		for s in pts.size() - 1:
			var w := lerpf(float(ld[4]), float(ld[4]) * 0.60, float(s) / float(steps))
			_link(_sealed, pts[s], pts[s + 1], w, _tracery_mat)

	# 3. Layered luminous wisps (bright core + colored additive glow halo) orbiting trunk & crown
	var core_mesh := SphereMesh.new()
	core_mesh.radius = 0.040
	core_mesh.height = 0.080
	core_mesh.radial_segments = 8
	core_mesh.rings = 4

	var halo_mesh := SphereMesh.new()
	halo_mesh.radius = 0.115
	halo_mesh.height = 0.230
	halo_mesh.radial_segments = 8
	halo_mesh.rings = 4

	for i in 18:
		var wisp := Node3D.new()
		_put(wisp, core_mesh, _wisp_core_mat, Vector3.ZERO, Vector3.ZERO, false)
		_put(wisp, halo_mesh, _wisp_halo_mat, Vector3.ZERO, Vector3.ZERO, false)
		_sealed.add_child(wisp)
		_wisps.append(wisp)

	# 4. Warm amber / cool blue glowing lights
	_seal_light = OmniLight3D.new()
	_seal_light.position = Vector3(0.0, 1.50, -4.85)
	_seal_light.omni_range = 6.8
	_seal_light.light_energy = 2.0
	_sealed.add_child(_seal_light)

	_crown_light = OmniLight3D.new()
	_crown_light.position = Vector3(0.0, 3.70, -5.25)
	_crown_light.omni_range = 6.5
	_crown_light.light_energy = 1.4
	_sealed.add_child(_crown_light)

	_apply_pledge_palette(0)


static func _make_bell_mesh() -> ArrayMesh:
	# Single seamless revolved Romanian church bell shell (zero internal seams when translucent).
	var profile: Array[Vector2] = [
		Vector2(0.000, 0.305),
		Vector2(0.082, 0.295),
		Vector2(0.145, 0.255),
		Vector2(0.158, 0.185),
		Vector2(0.180, 0.060),
		Vector2(0.218, -0.075),
		Vector2(0.285, -0.200),
		Vector2(0.342, -0.295),
		Vector2(0.320, -0.312),
		Vector2(0.286, -0.292),
	]
	var segs := 20
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in profile.size() - 1:
		var p0 := profile[r]
		var p1 := profile[r + 1]
		for s in segs:
			var a0 := float(s) * TAU / float(segs)
			var a1 := float(s + 1) * TAU / float(segs)
			var v00 := Vector3(cos(a0) * p0.x, p0.y, sin(a0) * p0.x)
			var v10 := Vector3(cos(a1) * p0.x, p0.y, sin(a1) * p0.x)
			var v01 := Vector3(cos(a0) * p1.x, p1.y, sin(a0) * p1.x)
			var v11 := Vector3(cos(a1) * p1.x, p1.y, sin(a1) * p1.x)
			st.add_vertex(v00)
			st.add_vertex(v10)
			st.add_vertex(v11)
			st.add_vertex(v00)
			st.add_vertex(v11)
			st.add_vertex(v01)
	st.generate_normals()
	return st.commit()


func _build_well_apparition() -> void:
	_well_vision = Node3D.new()
	_well_vision.name = 'BellApparition'
	_well_vision.position = WELL_CENTER
	_well_root.add_child(_well_vision)

	# 1. Enchanted shimmering mirror-water surface inside the brick well rim (y = 1.07, radius 0.86)
	var well_mat := ShaderMaterial.new()
	well_mat.shader = WELL_SHADER
	well_mat.set_shader_parameter('ripple_period', RIPPLE_PERIOD)

	var mirror := PlaneMesh.new()
	mirror.size = Vector2(1.72, 1.72)
	_put(_well_vision, mirror, well_mat, Vector3(0.0, 1.07, 0.0), Vector3.ZERO, false)

	# 2. Seamless spectral reflected village bell hovering cleanly between water (1.07) & windlass (2.04)
	var app_mat := ShaderMaterial.new()
	app_mat.shader = APPARITION_SHADER
	app_mat.set_shader_parameter('ripple_period', RIPPLE_PERIOD)

	_bell_pivot = Node3D.new()
	_bell_pivot.name = 'SpectralBell'
	_bell_pivot.position = Vector3(0.0, 1.48, 0.0)
	_bell_pivot.scale = Vector3.ONE * 0.88
	_well_vision.add_child(_bell_pivot)

	_put(_bell_pivot, _make_bell_mesh(), app_mat, Vector3.ZERO, Vector3.ZERO, false)

	var loop := TorusMesh.new()
	loop.inner_radius = 0.036
	loop.outer_radius = 0.064
	loop.rings = 12
	loop.ring_segments = 6
	_put(_bell_pivot, loop, app_mat, Vector3(0.0, 0.335, 0.0), Vector3.ZERO, false)

	var clapper_mesh := SphereMesh.new()
	clapper_mesh.radius = 0.066
	clapper_mesh.height = 0.132
	clapper_mesh.radial_segments = 10
	clapper_mesh.rings = 6
	_bell_clapper = _put(_bell_pivot, clapper_mesh, app_mat, Vector3(0.0, -0.31, 0.0), Vector3.ZERO, false)

	# Glowing crimson-gold apparition fracture seam across the front (+Z) bell wall
	var crack_mat := StandardMaterial3D.new()
	crack_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	crack_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	crack_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	crack_mat.albedo_color = Color(1.0, 0.24, 0.12, 0.92)
	var crack_pts := [
		Vector3(0.012, 0.18, 0.165),
		Vector3(-0.022, 0.05, 0.188),
		Vector3(0.026, -0.08, 0.226),
		Vector3(-0.016, -0.20, 0.292),
		Vector3(0.020, -0.30, 0.348),
	]
	for i in crack_pts.size() - 1:
		_link(_bell_pivot, crack_pts[i], crack_pts[i + 1], 0.011, crack_mat)

	# 3. Rising aqua-gold reflection motes drifting up from the well mirror
	var mote_mesh := SphereMesh.new()
	mote_mesh.radius = 0.034
	mote_mesh.height = 0.068
	mote_mesh.radial_segments = 6
	mote_mesh.rings = 4
	var mote_mat := StandardMaterial3D.new()
	mote_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mote_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mote_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mote_mat.albedo_color = Color(0.56, 0.92, 0.98, 0.78)
	for i in 10:
		_well_motes.append(_put(_well_vision, mote_mesh, mote_mat, Vector3(0.0, 1.2, 0.0), Vector3.ZERO, false))

	# 4. Luminous reflection light illuminating the well's clay rim & timber windlass
	_well_light = OmniLight3D.new()
	_well_light.position = Vector3(0.0, 1.48, 0.0)
	_well_light.light_color = Color('7ce0ec')
	_well_light.omni_range = 5.5
	_well_light.light_energy = 1.95
	_well_vision.add_child(_well_light)


func _process(delta: float) -> void:
	if not _built:
		return
	_clock += delta

	if _wound.visible:
		var beat := pow(0.5 + 0.5 * sin(_clock * 2.4), 2.0)
		_wound_light.light_energy = 1.30 + 1.05 * beat
		for i in _sap_drops.size():
			var u := fposmod(_clock * 0.42 + float(i) * 0.25, 1.0)
			var drop := _sap_drops[i]
			var x_off := sin(float(i) * 2.3) * 0.12
			if u < 0.22:
				var swell := u / 0.22
				drop.position = WOUND_POS + Vector3(x_off, -0.05 - swell * 0.04, 0.025)
				drop.scale = Vector3(0.55 + 0.45 * swell, 0.55 + 0.55 * swell, 0.55 + 0.45 * swell)
			else:
				var fall := (u - 0.22) / 0.78
				var y := lerpf(WOUND_POS.y - 0.09, 0.06, fall * fall)
				var z := lerpf(WOUND_POS.z + 0.03, -5.42, fall)
				drop.position = Vector3(x_off * (1.0 + 0.4 * fall), y, z)
				drop.scale = Vector3(0.70, 1.32, 0.70)
		for i in _wound_motes.size():
			var u := fposmod(_clock * 0.24 + float(i) * 0.125, 1.0)
			var a := _clock * 0.9 + float(i) * 1.35
			_wound_motes[i].position = Vector3(
				sin(a) * (0.28 + 0.34 * u),
				0.28 + u * 1.42,
				-5.46 + cos(a * 0.8) * 0.16
			)
			_wound_motes[i].scale = Vector3.ONE * maxf(0.01, sin(u * PI) * 1.05)

	if _sealed.visible:
		var breath := 0.5 + 0.5 * sin(_clock * 1.45)
		_seal_light.light_energy = 1.70 + 0.70 * breath
		_crown_light.light_energy = 1.15 + 0.55 * (1.0 - breath)
		for i in _wisps.size():
			var layer := float(i % 3)
			var phase := _clock * (0.52 + 0.14 * layer) + float(i) * (TAU / 18.0)
			var lift := fposmod(_clock * (0.09 + 0.02 * layer) + float(i) / 18.0, 1.0)
			var rad := 1.38 + 0.52 * layer + 0.20 * sin(phase * 1.7 + float(i))
			var y := 0.52 + lift * 4.20 + 0.18 * sin(phase * 2.1)
			_wisps[i].position = Vector3(cos(phase) * rad, y, -6.28 + sin(phase) * (rad * 0.76))
			var pulse := sin(lift * PI) * (0.68 + 0.36 * sin(_clock * 3.2 + float(i) * 1.7))
			_wisps[i].scale = Vector3.ONE * maxf(0.01, pulse)

	if _well_vision.visible:
		var sway := sin(_clock * 1.35)
		_bell_pivot.position.y = 1.48 + 0.055 * sin(_clock * 1.9)
		_bell_pivot.rotation.z = sway * 0.08
		_bell_pivot.rotation.y = _clock * 0.25
		_bell_clapper.position.x = -sway * 0.042
		var drop_phase := fposmod(_clock / RIPPLE_PERIOD, 1.0)
		var flash := pow(maxf(0.0, 1.0 - drop_phase * 2.2), 2.0)
		_well_light.light_energy = 1.70 + 1.10 * flash
		_well_light.light_color = Color('7ce0ec').lerp(Color('ff6d44'), flash * 0.45)
		for i in _well_motes.size():
			var u := fposmod(_clock * 0.28 + float(i) * 0.1, 1.0)
			var a := _clock * 0.85 + float(i) * (TAU / 10.0)
			var rad := 0.22 + 0.42 * (1.0 - u * 0.45)
			_well_motes[i].position = Vector3(cos(a) * rad, 1.12 + u * 1.05, sin(a) * rad)
			_well_motes[i].scale = Vector3.ONE * maxf(0.01, sin(u * PI) * 0.92)


static func _mat(color: Color, roughness: float, metallic := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m


static func _put(
	parent: Node3D,
	mesh: Mesh,
	material: Material,
	pos: Vector3,
	rot: Vector3,
	shadows := true
) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	node.rotation = rot
	if not shadows:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


static func _link(parent: Node3D, a: Vector3, b: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var dist := a.distance_to(b)
	if dist < 0.001:
		return null
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius * 1.08
	cyl.height = dist
	cyl.radial_segments = 6
	cyl.rings = 0
	var node := MeshInstance3D.new()
	node.mesh = cyl
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.transform = Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) * 0.5)
	parent.add_child(node)
	return node
