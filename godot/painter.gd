extends RefCounted

# Painterly Romanian dark-fantasy lighting & shading pass for the valley.
# Invoked immediately after ground.build(sites). Uses procedural brushstroke
# textures and lightweight custom shaders compatible with WebGL (gl_compatibility).

const SUN_DIR := Vector3(-0.493, 0.332, -0.805)

static var _brush_tex: ImageTexture = null
static var _shaders: Dictionary = {}


static func apply(ground: Node3D) -> void:
	if ground == null:
		return
	var brush := _get_brush_texture()
	var forms: Dictionary = {}
	var raw_forms = ground.get('_forms')
	if raw_forms is Dictionary:
		forms = raw_forms

	var foliage_mat := _make_foliage_mat(brush)
	var pine_mat := _make_pine_mat(brush)
	var prop_mat := _make_surface_mat(brush, Color.WHITE, true, true, 0.88, 0.28)
	var amber_mat := _make_amber_mat()
	var ridge_mat := _make_ridge_mat(brush)
	var arch_cache: Dictionary = {}

	var dir_lights: Array[DirectionalLight3D] = []
	_walk(ground, forms, brush, foliage_mat, pine_mat, prop_mat, amber_mat, ridge_mat, arch_cache, dir_lights)
	_tune_lights(dir_lights)


static func _walk(
	node: Node,
	forms: Dictionary,
	brush: ImageTexture,
	foliage_mat: ShaderMaterial,
	pine_mat: ShaderMaterial,
	prop_mat: ShaderMaterial,
	amber_mat: ShaderMaterial,
	ridge_mat: ShaderMaterial,
	arch_cache: Dictionary,
	dir_lights: Array[DirectionalLight3D]
) -> void:
	if node is WorldEnvironment:
		_tune_environment(node as WorldEnvironment)
	elif node is DirectionalLight3D:
		dir_lights.append(node as DirectionalLight3D)
	elif node is OmniLight3D:
		var omni := node as OmniLight3D
		omni.light_color = omni.light_color.lerp(Color('ff9c4a'), 0.40)
		omni.light_energy = clampf(omni.light_energy * 1.18, 0.8, 2.2)
		omni.omni_range *= 1.14
	elif node is MultiMeshInstance3D:
		_style_multimesh(node as MultiMeshInstance3D, forms, foliage_mat, pine_mat, prop_mat, amber_mat)
	elif node is MeshInstance3D:
		_style_mesh(node as MeshInstance3D, brush, ridge_mat, arch_cache)

	for child in node.get_children():
		_walk(child, forms, brush, foliage_mat, pine_mat, prop_mat, amber_mat, ridge_mat, arch_cache, dir_lights)


static func _tune_environment(world: WorldEnvironment) -> void:
	var env := world.environment
	if env == null:
		return
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.tonemap_white = 1.75
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.50
	env.ambient_light_color = Color('a6b2e6')
	env.ambient_light_energy = 0.66
	env.fog_enabled = true
	env.fog_light_color = Color('857190')
	env.fog_light_energy = 0.96
	env.fog_sun_scatter = 0.30
	env.fog_density = 0.0033
	env.fog_sky_affect = 0.14
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.02
	env.adjustment_contrast = 1.04
	env.adjustment_saturation = 1.08


static func _tune_lights(lights: Array[DirectionalLight3D]) -> void:
	if lights.is_empty():
		return
	var sun: DirectionalLight3D = lights[0]
	var fill: DirectionalLight3D = lights[1] if lights.size() > 1 else null
	if fill != null and fill.light_color.r > sun.light_color.r:
		var swap := sun
		sun = fill
		fill = swap

	# Warm low-angle Carpathian sunset key for long silhouettes and golden facade light.
	sun.rotation_degrees = Vector3(-20.5, -149.0, 0.0)
	sun.light_color = Color('ffc482')
	sun.light_energy = 1.24
	sun.shadow_bias = 0.035
	sun.shadow_normal_bias = 1.15
	sun.shadow_blur = 1.45

	# Cool twilight periwinkle fill from the opposite azimuth for crisp shadow detail.
	if fill != null:
		fill.rotation_degrees = Vector3(-29.0, 34.0, 0.0)
		fill.light_color = Color('a2befc')
		fill.light_energy = 0.68


static func _style_multimesh(
	item: MultiMeshInstance3D,
	forms: Dictionary,
	foliage_mat: ShaderMaterial,
	pine_mat: ShaderMaterial,
	prop_mat: ShaderMaterial,
	amber_mat: ShaderMaterial
) -> void:
	if item.multimesh == null or item.multimesh.mesh == null:
		return
	var mesh := item.multimesh.mesh
	if not item.multimesh.use_colors:
		if item.material_override is StandardMaterial3D:
			var sm := item.material_override as StandardMaterial3D
			item.material_override = _make_surface_mat(_get_brush_texture(), sm.albedo_color, false, false, sm.roughness, 0.24)
		return
	if mesh == forms.get('amber'):
		item.material_override = amber_mat
	elif mesh == forms.get('grass') or mesh == forms.get('fern'):
		item.material_override = foliage_mat
	elif mesh == forms.get('pine'):
		item.material_override = pine_mat
	else:
		item.material_override = prop_mat


static func _style_mesh(
	item: MeshInstance3D,
	brush: ImageTexture,
	ridge_mat: ShaderMaterial,
	arch_cache: Dictionary
) -> void:
	if item.mesh == null:
		return
	if item.material_override is StandardMaterial3D:
		var sm := item.material_override as StandardMaterial3D
		if sm.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED and sm.vertex_color_use_as_albedo and sm.cull_mode == BaseMaterial3D.CULL_DISABLED:
			item.material_override = ridge_mat
		elif sm.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED and sm.vertex_color_use_as_albedo and sm.albedo_texture == null:
			item.material_override = _make_surface_mat(brush, sm.albedo_color, true, sm.vertex_color_is_srgb, sm.roughness, 0.28, sm.cull_mode == BaseMaterial3D.CULL_DISABLED)
		return
	if item.material_override != null:
		return

	# Imported .glb village buildings & landmarks: painterly shading while preserving colors & emissive windows.
	for si in item.mesh.get_surface_count():
		var mat: Material = item.mesh.surface_get_material(si)
		if not (mat is StandardMaterial3D):
			continue
		var sm := mat as StandardMaterial3D
		if sm.albedo_texture != null or sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		if sm.emission_enabled or sm.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
			var lit := sm.duplicate() as StandardMaterial3D
			if lit.emission_enabled:
				lit.emission_energy_multiplier = maxf(lit.emission_energy_multiplier, 1.35)
			item.set_surface_override_material(si, lit)
			continue
		var key := '%s_%s_%s_%.2f_%s' % [
			sm.albedo_color.to_html(false),
			str(sm.vertex_color_use_as_albedo),
			str(sm.vertex_color_is_srgb),
			sm.roughness,
			str(sm.cull_mode == BaseMaterial3D.CULL_DISABLED),
		]
		if not arch_cache.has(key):
			arch_cache[key] = _make_surface_mat(
				brush,
				sm.albedo_color,
				sm.vertex_color_use_as_albedo,
				sm.vertex_color_is_srgb,
				sm.roughness,
				0.26,
				sm.cull_mode == BaseMaterial3D.CULL_DISABLED
			)
		item.set_surface_override_material(si, arch_cache[key])


static func _get_brush_texture() -> ImageTexture:
	if _brush_tex != null:
		return _brush_tex
	const S := 64
	var img := Image.create_empty(S, S, false, Image.FORMAT_RGB8)
	for y in S:
		var v := TAU * float(y) / float(S)
		for x in S:
			var u := TAU * float(x) / float(S)
			var s1 := 0.5 + 0.25 * sin(u * 2.0 + sin(v * 3.0) * 1.1) + 0.16 * sin(u * 5.0 - v * 2.0) + 0.09 * cos(u * 9.0 + v * 4.0)
			var s2 := 0.5 + 0.26 * sin(v * 3.0 + cos(u * 2.0) * 1.2) + 0.15 * cos(u * 4.0 + v * 6.0) + 0.09 * sin(v * 11.0 - u * 3.0)
			var tooth := 0.5 + 0.22 * sin(u * 13.0 + v * 7.0) * cos(u * 5.0 - v * 11.0) + 0.18 * sin(u * 19.0 - v * 17.0)
			img.set_pixel(x, y, Color(clampf(s1, 0.0, 1.0), clampf(s2, 0.0, 1.0), clampf(tooth, 0.0, 1.0)))
	img.generate_mipmaps()
	_brush_tex = ImageTexture.create_from_image(img)
	return _brush_tex


static func _shader(key: String, code: String) -> Shader:
	if not _shaders.has(key):
		var sh := Shader.new()
		sh.code = code
		_shaders[key] = sh
	return _shaders[key]


static func _make_foliage_mat(brush: ImageTexture) -> ShaderMaterial:
	var sh := _shader('foliage', '''shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform sampler2D brush_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 sun_dir = vec3(-0.493, 0.332, -0.805);

varying vec3 world;
varying float v_height;
varying vec3 v_col;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float tip = clamp(VERTEX.y * 1.65, 0.0, 1.0);
	float sway = sin(TIME * 1.85 + w.x * 0.65 + w.z * 0.45) * 0.044 + sin(TIME * 3.2 - w.z * 0.9) * 0.016;
	VERTEX.x += sway * tip * tip;
	VERTEX.z += sway * 0.55 * tip * tip;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_height = tip;
	v_col = pow(max(COLOR.rgb, vec3(0.0)), vec3(1.38));
}

void fragment() {
	float b = texture(brush_tex, world.xz * 0.22).r;
	// Grounded deep olive-moss base blending into the meadow, warm sage-gold sunlit tips.
	vec3 root_col = v_col * vec3(0.56, 0.64, 0.54);
	vec3 tip_col = v_col * vec3(1.18, 1.15, 0.80);
	vec3 col = mix(root_col, tip_col, smoothstep(0.05, 0.90, v_height));
	col *= 0.88 + 0.22 * b;
	ALBEDO = col;
	ROUGHNESS = 0.92;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float wrap = clamp((ndl + 0.55) / 1.55, 0.0, 1.0);
	float lit = mix(wrap, smoothstep(0.08, 0.88, wrap), 0.38) * ATTENUATION;
	float back = pow(max(dot(VIEW, -LIGHT), 0.0), 2.8) * v_height * ATTENUATION;
	vec3 cool_shadow = vec3(0.16, 0.20, 0.32) * (1.0 - ATTENUATION) * 0.34;
	DIFFUSE_LIGHT += ALBEDO * (LIGHT_COLOR * (lit + back * 0.45) * 0.85 + cool_shadow);
}
''')
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter('brush_tex', brush)
	mat.set_shader_parameter('sun_dir', SUN_DIR)
	return mat


static func _make_pine_mat(brush: ImageTexture) -> ShaderMaterial:
	var sh := _shader('pine', '''shader_type spatial;
render_mode specular_disabled;

uniform sampler2D brush_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 sun_dir = vec3(-0.493, 0.332, -0.805);

varying vec3 world;
varying float v_local_y;
varying vec3 v_col;
varying vec3 v_world_n;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float gust = sin(TIME * 1.25 + w.x * 0.28 + w.z * 0.21) * 0.024;
	VERTEX.x += gust * smoothstep(-0.35, 0.5, VERTEX.y);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_local_y = VERTEX.y;
	v_col = pow(max(COLOR.rgb, vec3(0.0)), vec3(1.25));
	v_world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 b = texture(brush_tex, world.xz * 0.34 + vec2(world.y * 0.26)).rgb;
	float stroke = mix(b.r, b.g, 0.5);
	// Lush Carpathian spruce: cool indigo-teal bough undersides, sunlit sage-gold upper crests.
	float bough_ao = smoothstep(-0.46, 0.36, v_local_y);
	vec3 shadow_spruce = v_col * vec3(0.64, 0.74, 0.92);
	vec3 crown_spruce = v_col * vec3(1.20, 1.20, 1.00);
	vec3 col = mix(shadow_spruce, crown_spruce, bough_ao * 0.74 + 0.20);
	col *= 0.87 + 0.25 * smoothstep(0.18, 0.84, stroke);
	// Warm sunset grazing kiss on sunward needles for readable layered bough silhouettes.
	float sun_kiss = smoothstep(0.08, 0.80, dot(normalize(v_world_n), normalize(sun_dir))) * (0.35 + 0.65 * bough_ao);
	col += vec3(0.18, 0.11, 0.048) * sun_kiss * 0.62;
	ALBEDO = col;
	ROUGHNESS = 0.92;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float wrap = clamp((ndl + 0.36) / 1.36, 0.0, 1.0);
	float painterly = mix(wrap, smoothstep(0.08, 0.86, wrap), 0.42);
	float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 2.7) * max(ndl + 0.38, 0.0) * 0.42;
	vec3 cool_bounce = vec3(0.17, 0.21, 0.34) * (1.0 - painterly * ATTENUATION) * 0.38;
	DIFFUSE_LIGHT += ALBEDO * (LIGHT_COLOR * (painterly * ATTENUATION + rim * ATTENUATION) * 0.88 + cool_bounce);
}
''')
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter('brush_tex', brush)
	mat.set_shader_parameter('sun_dir', SUN_DIR)
	return mat


static func _make_surface_mat(
	brush: ImageTexture,
	albedo: Color,
	use_vc: bool,
	srgb_vc: bool,
	roughness: float,
	rim_strength: float,
	double_sided: bool = false
) -> ShaderMaterial:
	var key := 'surface_ds' if double_sided else 'surface'
	var cull := 'render_mode cull_disabled;' if double_sided else ''
	var sh := _shader(key, '''shader_type spatial;
%s

uniform sampler2D brush_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float use_vc = 1.0;
uniform float srgb_vc = 1.0;
uniform float rough_val = 0.88;
uniform float rim_amt = 0.28;

varying vec3 world;
varying vec3 v_col;
varying float f_stroke;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Rich gouache pigment curve that keeps dark slate stonework and shadow faces readable.
	vec3 vc = mix(COLOR.rgb, pow(max(COLOR.rgb, vec3(0.0)), vec3(1.18)), srgb_vc);
	v_col = mix(vec3(1.0), vc, use_vc) * tint.rgb;
}

void fragment() {
	vec3 b1 = texture(brush_tex, world.xz * 0.42 + vec2(world.y * 0.24)).rgb;
	vec3 b2 = texture(brush_tex, world.xy * 0.46 + vec2(world.z * 0.32)).rgb;
	float stroke = mix(b1.r, b2.g, 0.5);
	float tooth = mix(b1.b, b2.b, 0.5);
	float dab = smoothstep(0.20, 0.82, stroke);

	// Subtle grounding AO near the earth so stonework, posts, and walls sit cleanly anchored.
	float ground_ao = mix(0.86, 1.0, smoothstep(-0.08, 0.36, world.y));
	vec3 col = v_col * ground_ao * (0.91 + 0.16 * dab + 0.05 * (tooth - 0.5));
	ALBEDO = col;
	ROUGHNESS = clamp(rough_val + (stroke - 0.5) * 0.12, 0.35, 0.98);
	f_stroke = stroke - 0.5;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float wrap = clamp((ndl + 0.28) / 1.28, 0.0, 1.0);
	float painterly = mix(wrap, smoothstep(0.08, 0.86, wrap + f_stroke * 0.08), 0.42);
	float lit = painterly * ATTENUATION;
	// Warm/cool twilight rim to separate roofs, stones, bell, and canopies cleanly from mist.
	float fresnel = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0);
	float rim = fresnel * clamp(ndl + 0.48, 0.0, 1.0) * ATTENUATION * rim_amt;
	vec3 cool_shadow = vec3(0.17, 0.21, 0.34) * (1.0 - lit) * 0.38;
	DIFFUSE_LIGHT += ALBEDO * (LIGHT_COLOR * (lit + rim) * 0.87 + cool_shadow);
}
''' % cull)
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter('brush_tex', brush)
	mat.set_shader_parameter('tint', albedo)
	mat.set_shader_parameter('use_vc', 1.0 if use_vc else 0.0)
	mat.set_shader_parameter('srgb_vc', 1.0 if srgb_vc else 0.0)
	mat.set_shader_parameter('rough_val', roughness)
	mat.set_shader_parameter('rim_amt', rim_strength)
	return mat


static func _make_amber_mat() -> ShaderMaterial:
	var sh := _shader('amber', '''shader_type spatial;
render_mode unshaded, shadows_disabled;

varying vec3 world;
varying vec3 v_col;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_col = pow(max(COLOR.rgb, vec3(0.0)), vec3(1.4));
}

void fragment() {
	float flicker = 0.94 + 0.08 * sin(TIME * 4.6 + world.x * 1.9 + world.z * 1.3)
		+ 0.04 * sin(TIME * 9.3 - world.x * 3.1);
	ALBEDO = v_col * 1.32 * flicker;
}
''')
	var mat := ShaderMaterial.new()
	mat.shader = sh
	return mat


static func _make_ridge_mat(brush: ImageTexture) -> ShaderMaterial:
	var sh := _shader('ridge', '''shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D brush_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 sun_dir = vec3(-0.493, 0.332, -0.805);

varying vec3 world;
varying vec3 v_col;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_col = pow(max(COLOR.rgb, vec3(0.0)), vec3(1.50));
}

void fragment() {
	vec3 view_dir = normalize(INV_VIEW_MATRIX[3].xyz - world);
	vec3 dx = dFdx(world);
	vec3 dy = dFdy(world);
	vec3 raw_n = cross(dy, dx);
	float len_n = length(raw_n);
	vec3 n = len_n > 0.0001 ? (raw_n / len_n) : vec3(0.0, 1.0, 0.0);
	if (dot(n, view_dir) < 0.0) {
		n = -n;
	}

	float dist = length(INV_VIEW_MATRIX[3].xyz - world);
	float far_band = smoothstep(55.0, 210.0, dist);
	vec3 b = texture(brush_tex, vec2(world.x * 0.018 + world.z * 0.014, world.y * 0.032)).rgb;
	float stroke = smoothstep(0.18, 0.84, mix(b.r, b.g, 0.5));

	// Warm sunset raking glow on sunward Carpathian slopes, deep twilight indigo on shaded faces.
	float sun_face = smoothstep(-0.18, 0.68, dot(n, normalize(sun_dir)));
	float high = smoothstep(-2.0, 26.0, world.y);
	vec3 shadow_col = v_col * vec3(0.58, 0.64, 0.90);
	vec3 sunlit_col = mix(v_col * vec3(1.26, 0.96, 0.84), vec3(0.84, 0.48, 0.36), 0.30 + 0.24 * far_band);
	vec3 col = mix(shadow_col, sunlit_col, sun_face * (0.42 + 0.58 * high));
	col *= 0.90 + 0.18 * stroke;

	// Atmospheric depth wash & misty valley-base softening so distant ridges feel hand-painted.
	vec3 haze_col = mix(vec3(0.24, 0.25, 0.39), vec3(0.58, 0.38, 0.42), smoothstep(-0.3, 0.8, -normalize(world).x * 0.55 - normalize(world).z * 0.83));
	float base_mist = (1.0 - smoothstep(-3.0, 11.5, world.y)) * (0.40 + 0.22 * far_band);
	col = mix(col, haze_col, clamp(far_band * 0.44 + base_mist, 0.0, 0.78));

	ALBEDO = col;
}
''')
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter('brush_tex', brush)
	mat.set_shader_parameter('sun_dir', SUN_DIR)
	return mat
