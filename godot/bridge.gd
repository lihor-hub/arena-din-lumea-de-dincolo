extends Node3D

const F = preload('res://form.gd')
const STONE := ['384050', '414654', '414d57', '4c4a59', '394b53', '4d515b', '3b4053', '4b4d60']
const IRON := '26242d'
const BRONZE := '6f5143'
const LANTERN_X := [-6.28, -3.14, 3.14, 6.28]

# Stone is shaded in world space so the grain keeps its scale across blocks.
const STONE_SHADER := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
varying vec3 world;
varying vec3 stone_normal;
float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.13, 0.61, 0.37)) * 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float grain(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x),
		mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x),
		mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	stone_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	float wash = grain(world * vec3(5.0, 17.0, 7.0));
	float age = grain(world * vec3(2.4, 6.0, 2.8) + 10.0);
	vec3 flakes = world * 61.0;
	float grit = mix(hash(floor(flakes)), 0.5, smoothstep(0.35, 1.1, length(fwidth(flakes))));
	vec3 stone = COLOR.rgb * (0.69 + 0.38 * wash + 0.19 * grit);
	stone *= mix(vec3(0.82, 0.94, 1.13), vec3(1.05, 1.14, 0.97), age);
	float lichen = smoothstep(0.61, 0.80, age * 0.76 + wash * 0.24);
	stone = mix(stone, stone * vec3(1.22, 1.4, 1.04), lichen * 0.53);
	stone *= 0.75 + 0.25 * smoothstep(-1.57, -1.26, world.z) * smoothstep(-0.15, -0.02, world.y);
	ALBEDO = stone * (0.89 + 0.11 * max(stone_normal.y, 0.0));
	ROUGHNESS = 0.95;
}
"""

const CLOTH_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
varying float side;
float diamond(vec2 p, float lo, float hi) {
	return 1.0 - smoothstep(lo, hi, abs(p.x) + abs(p.y));
}
void vertex() {
	float u = UV.x, v = UV.y;
	side = sign(MODEL_MATRIX[3].x);
	float t = TIME * 1.9 + side * 2.1;
	float a = u * 11.0 - v * 3.8 + t;
	float b = v * 8.0 - t * 1.18;
	float hang = v * (0.28 + 0.72 * v);
	float wave = 0.117 * sin(a) + 0.066 * sin(b);
	VERTEX.z += hang * wave;
	VERTEX.x += hang * (0.065 * sin(b * 0.55) + 0.037);
	VERTEX.y += v * v * (0.020 * cos(a) + 0.014 * sin(b));
	NORMAL = normalize(vec3(-hang * 0.117 * cos(a) * 11.0 / 0.71,
		((0.28 + 1.44 * v) * wave + hang * (-0.445 * cos(a) + 0.528 * cos(b))) / 1.23, 1.0));
}
void fragment() {
	vec2 uv = UV;
	float selvedge = min(uv.x, 1.0 - uv.x);
	float warp = sin(uv.x * 540.0) * sin(uv.y * 620.0);
	float wear = sin(uv.x * 29.0 + sin(uv.y * 37.0)) * cos(uv.y * 22.0 - uv.x * 11.0);
	vec3 dye = mix(vec3(0.106, 0.235, 0.26), vec3(0.37, 0.092, 0.11), step(side, 0.0));
	float braid = 1.0 - smoothstep(0.009, 0.019, abs(selvedge - 0.060));
	braid *= 0.58 + 0.42 * smoothstep(-0.4, 0.4, sin(uv.y * 147.0 + uv.x * 39.0));
	float crossbands = 1.0 - smoothstep(0.007, 0.014, min(abs(uv.y - 0.155), abs(uv.y - 0.738)));
	vec2 p = (uv - vec2(0.5, 0.443)) * vec2(1.0, 1.53);
	float ring = diamond(p, 0.302, 0.314) - diamond(p, 0.276, 0.287);
	vec2 q = abs(p);
	float petals = max(diamond(vec2(q.x * 2.1, q.y - 0.098), 0.085, 0.098),
		diamond(vec2(q.y * 2.1, q.x - 0.098), 0.085, 0.098));
	petals = max(petals, diamond(q - vec2(0.077), 0.033, 0.042));
	float stitches = diamond(vec2(fract(uv.x * 8.0) - 0.5, (uv.y - 0.803) * 17.0), 0.20, 0.27);
	float gold = max(max(braid, crossbands), max(stitches, max(ring, petals)));
	gold *= 0.88 + 0.1 * wear;
	vec3 thread = vec3(0.74, 0.53, 0.27);
	ALBEDO = mix(dye, thread, gold) * (0.87 + 0.08 * warp + 0.1 * wear);
	ALBEDO *= 0.75 + 0.25 * smoothstep(0.0, 0.135, selvedge);
	ROUGHNESS = 1.0;
}
"""

const FLAME_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
varying float phase;
void vertex() { phase = MODEL_MATRIX[3].x * 1.5; }
void fragment() {
	float y = 1.0 - UV.y;
	float t = TIME * 7.5 + phase;
	float tip = 0.93 + 0.035 * sin(t) + 0.035 * sin(t * 1.73);
	float h = y / tip;
	float x = UV.x - 0.5 - h * h * (0.16 * sin(4.0 * h - t) + 0.07 * cos(t * 1.83));
	float width = 0.38 * pow(max(1.0 - h, 0.0), 0.79) * smoothstep(0.0, 0.19, h);
	float body = 1.0 - smoothstep(max(width - 0.07, 0.0), width + 0.018, abs(x));
	float core = (1.0 - smoothstep(0.025, 0.18, abs(x))) * (1.0 - smoothstep(0.25, 0.74, h));
	ALBEDO = mix(vec3(1.0, 0.27, 0.045), vec3(1.0, 0.85, 0.48), core);
	ALPHA = body * smoothstep(0.0, 0.10, h) * (1.0 - smoothstep(0.89, 1.0, h));
}
"""

const HALO_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled;
varying float phase;
void vertex() { phase = MODEL_MATRIX[3].x * 1.5; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float glow = max(0.0, 1.0 - dot(p, p));
	ALBEDO = vec3(1.0, 0.32, 0.07);
	ALPHA = glow * glow * glow * (0.17 + 0.023 * sin(TIME * 7.5 + phase));
}
"""

const MIST_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
void fragment() {
	vec2 p = UV;
	p.x += TIME * 0.008;
	float drift = sin(26.0 * p.x) + 0.36 * sin(66.0 * p.x + 12.0 * p.y);
	float ribbon = p.y + drift * 0.11;
	float softness = max(0.0, 1.0 - abs(ribbon - 0.57) * 3.9);
	float bounds = smoothstep(0.0, 0.24, UV.y) * (1.0 - smoothstep(0.69, 1.0, UV.y));
	ALBEDO = vec3(0.43, 0.60, 0.68);
	ALPHA = softness * softness * bounds * (0.13 + 0.055 * drift) * sin(UV.x * 3.14159);
}
"""

static var shaders: Dictionary[String, Shader] = {}

var lamps: Array[OmniLight3D] = []
var embers: MultiMesh
var elapsed := 0.0
var build_step := 0

# Each phase introduces a small set of materials to the first render.
func build_next() -> bool:
	match build_step:
		0: _build_lighting()
		1: _masonry()
		2: _carvings()
		3: _build_lanterns()
		4: _lantern_quads(FLAME_SHADER, 1.038, .017, Vector2(.171, .225))
		5: _lantern_quads(HALO_SHADER, 1.068, .135, Vector2(.75, .78))
		6: _standards()
		7: _quad(Vector3(0, .39, -2.28), Vector2(17, 1.02), _shader(MIST_SHADER))
	build_step += 1
	return build_step >= 8

func _build_lighting() -> void:
	var sky := QuadMesh.new()
	sky.size = Vector2(32,14.4)
	var panel := F.mesh(self,sky,Vector3(0,1.8,-11),'ffffff',true)
	panel.material_override.albedo_texture = preload('res://dusk.svg')
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color('bdaddb')
	env.ambient_light_energy = 0.4
	if RenderingServer.get_current_rendering_method() == 'forward_plus':
		env.ssao_enabled = true
		env.ssao_radius = .38
		env.ssao_intensity = 1.65
		env.glow_enabled = true
		env.glow_intensity = .45
		env.glow_hdr_threshold = .92
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-29,-26,0)
	sun.light_color = Color('ffdda8')
	sun.light_energy = 1.18
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 18
	var rim := DirectionalLight3D.new()
	add_child(rim)
	rim.rotation_degrees = Vector3(-7,161,0)
	rim.light_color = Color('ffc182')
	rim.light_energy = 1.08
	var gorge := OmniLight3D.new()
	add_child(gorge)
	gorge.position = Vector3(.42,1.24,-.78)
	gorge.light_color = Color('549cff')
	gorge.light_energy = .94
	gorge.omni_range = 5.2


func _build_lanterns() -> void:
	for x in LANTERN_X:
		_lantern(x)
	var spark := StandardMaterial3D.new()
	spark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark.vertex_color_use_as_albedo = true
	var mote := QuadMesh.new()
	mote.size = Vector2(1, 1)
	embers = _batch(mote, spark, lamps.size() * 6)
	embers.custom_aabb = AABB(Vector3(-7, .8, -2), Vector3(14, 1.4, 1))
	_process(0.0)

func _lantern_quads(code: String, y: float, z_offset: float, size: Vector2) -> void:
	var paint := _shader(code)
	for x in LANTERN_X:
		_quad(Vector3(x, y, -1.66 + z_offset), size, paint)

func _shader(code: String) -> ShaderMaterial:
	if not shaders.has(code):
		var shader := Shader.new()
		shader.code = code
		shaders[code] = shader
	var paint := ShaderMaterial.new()
	paint.shader = shaders[code]
	return paint

func _mesh(shape: Mesh, p: Vector3, paint: Material, shadows: bool) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.position = p
	node.material_override = paint
	if not shadows:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

func _quad(p: Vector3, size: Vector2, paint: Material) -> void:
	var shape := QuadMesh.new()
	shape.size = size
	_mesh(shape, p, paint, false)

func _batch(shape: Mesh, paint: Material, count: int, shadows := false) -> MultiMesh:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = shape
	batch.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	node.material_override = paint
	if not shadows:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return batch

# Godot's front faces use clockwise winding.
func _face(surface: SurfaceTool, points: PackedVector3Array) -> void:
	var normal := (points[2] - points[0]).cross(points[1] - points[0]).normalized()
	surface.set_normal(normal)
	for i in range(1, points.size() - 1):
		for j in [0, i, i + 1]:
			surface.add_vertex(points[j])

func _ashlar() -> Mesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[PackedVector3Array] = []
	for level in 4:
		var y: float = [-.5, -.36, .34, .5][level]
		var w := .47 if level == 0 or level == 3 else .5
		var c := .044
		var ring := PackedVector3Array()
		for p in [Vector2(-w+c,-w), Vector2(w-c,-w), Vector2(w,-w+c), Vector2(w,w-c),
				Vector2(w-c,w), Vector2(-w+c,w), Vector2(-w,w-c), Vector2(-w,-w+c)]:
			ring.append(Vector3(p.x, y, p.y))
		rings.append(ring)
	_face(surface, rings[3])
	for j in 3:
		for i in 8:
			var next := (i + 1) % 8
			_face(surface, PackedVector3Array([rings[j][i], rings[j][next], rings[j+1][next], rings[j+1][i]]))
	return surface.commit()

func _masonry() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3187
	F.box(self, Vector3(0, -.33, 0), Vector3(17, .50, 3.85), '212735')
	F.box(self, Vector3(0, .16, -1.66), Vector3(17, .34, .35), '262935')
	var stones: Array[Transform3D] = []
	var inks: Array[Color] = []
	for row in 6:
		var edge := -8.57
		for i in 23:
			var span := rng.randf_range(.63, .88)
			if i == 0 and row % 2 == 0:
				span *= .58
			var level := rng.randf_range(-.014, -.003)
			_block(stones, inks, Vector3(edge + span/2, level - .078, (row - 2.5) * .633),
				Vector3(span - .017, .156, .619), Color(STONE[rng.randi_range(0, 7)]))
			edge += span
	for course in 2:
		for i in range(-13, 14):
			var x := (i + .5 * course) * .654
			var color := Color(STONE[rng.randi_range(0, 7)]).darkened(.14)
			_block(stones, inks, Vector3(x, .079 + .153 * course, -1.66), Vector3(.637, .149, .379), color)
	for i in range(-10, 11):
		_block(stones, inks, Vector3(i * .83, .347, -1.66), Vector3(.823, .097, .484),
			Color(STONE[rng.randi_range(0, 7)]).lightened(.068))
	for i in range(-9, 10):
		_block(stones, inks, Vector3(i * .92, -.20, 1.91), Vector3(.907, .22, .16), Color('373b4c'))
		_block(stones, inks, Vector3(i * .92 + .31, -.39, 1.91), Vector3(.907, .17, .16), Color('292e41'))
	for x in LANTERN_X:
		for n in 4:
			var size := .48 if n in [0, 3] else .402
			var color := Color(STONE[rng.randi_range(0, 7)])
			_block(stones, inks, Vector3(x, .09 + n * .178, -1.66), Vector3(size, .172, size), color)
		_block(stones, inks, Vector3(x, .758, -1.66), Vector3(.535, .113, .535), Color('535265'))
	var batch := _batch(_ashlar(), _shader(STONE_SHADER), stones.size(), true)
	for i in stones.size():
		batch.set_instance_transform(i, stones[i])
		batch.set_instance_color(i, inks[i])

func _block(stones: Array[Transform3D], inks: Array[Color], p: Vector3, size: Vector3, ink: Color) -> void:
	stones.append(Transform3D(Basis.from_scale(size), p))
	inks.append(ink)

func _stroke(surface: SurfaceTool, p: Vector3, a: Vector2, b: Vector2, width: float, ink: Color) -> void:
	var d := (b - a).normalized()
	var offset := Vector2(-d.y, d.x) * width * .5
	var points := PackedVector3Array()
	for v in [a + offset, b + offset, b - offset, a - offset]:
		points.append(p + Vector3(v.x, v.y, 0))
	surface.set_color(ink)
	_face(surface, points)

func _incise(surface: SurfaceTool, p: Vector3, a: Vector2, b: Vector2, width: float) -> void:
	_stroke(surface, p + Vector3(0, -.008, 0), a, b, width, Color('666271'))
	_stroke(surface, p + Vector3(0, 0, .001), a, b, width, Color('252b3b'))

func _carvings() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(-10, 11):
		var x := (i + .5) * .654
		var p := Vector3(x, .229, -1.47)
		for j in 4:
			_incise(surface, p, Vector2.from_angle(PI*j/2)*.048, Vector2.from_angle(PI*(j+1)/2)*.048, .012)
		for s in [-1, 1]:
			_incise(surface, p, Vector2(s*.075, 0), Vector2(s*.122, .036), .011)
			_incise(surface, p, Vector2(s*.122, .036), Vector2(s*.163, .012), .011)
	# Eight-petal solar rosettes cut into the upper pier courses.
	for x in LANTERN_X:
		var p := Vector3(x, .446, -1.457)
		for i in 8:
			var radial := Vector2.from_angle(TAU * i / 8)
			var wing := radial.orthogonal() * .012
			_incise(surface, p, radial * .009, radial * .047 + wing, .008)
			_incise(surface, p, radial * .047 + wing, radial * .061, .008)
			_incise(surface, p, radial * .061, radial * .047 - wing, .008)
			_incise(surface, p, radial * .047 - wing, radial * .009, .008)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 1.0
	_mesh(surface.commit(), Vector3.ZERO, paint, false)

func _lantern(x: float) -> void:
	var p := Vector3(x, 0, -1.66)
	F.box(self, p + Vector3.UP * .831, Vector3(.291, .044, .291), IRON)
	F.box(self, p + Vector3.UP * .861, Vector3(.243, .029, .243), BRONZE)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			F.taper(self, p + Vector3(sx*.093, .866, sz*.093), p + Vector3(sx*.12, 1.217, sz*.12), .016, .012, IRON)
	F.box(self, p + Vector3.UP * 1.222, Vector3(.304, .032, .304), IRON)
	F.box(self, p + Vector3.UP * 1.242, Vector3(.285, .014, .285), BRONZE)
	var roof := F.taper(self, p + Vector3.UP * 1.246, p + Vector3.UP * 1.405, .199, .036, IRON)
	roof.mesh.radial_segments = 4
	roof.rotate_y(PI / 4)
	F.round_part(self, p + Vector3.UP * 1.42, Vector3(.06, .095, .06), BRONZE)
	F.taper(self, p + Vector3.UP * .874, p + Vector3.UP * .936, .049, .029, BRONZE)
	var light := OmniLight3D.new()
	add_child(light)
	light.position = p + Vector3(0, 1.057, .20)
	light.light_color = Color('ff9b50')
	light.omni_range = 2.6
	light.omni_attenuation = 1.44
	lamps.append(light)

func _standards() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 16:
		for i in 12:
			for offset in [Vector2i(0,0), Vector2i(1,0), Vector2i(0,1), Vector2i(1,0), Vector2i(1,1), Vector2i(0,1)]:
				var uv := Vector2(float(i+offset.x)/12.0, float(j+offset.y)/16.0)
				var notch := (.18 * (1.0 - absf(uv.x * 2.0 - 1.0)) + .014 * sin(uv.x * 52.0)) * pow(uv.y, 5)
				var edge := .007 * sin(uv.y * 66.0) * uv.y * absf(uv.x * 2.0 - 1.0)
				surface.set_uv(uv)
				surface.set_normal(Vector3.BACK)
				surface.add_vertex(Vector3((uv.x-.5)*.71 + edge, -uv.y*1.23 + notch, 0))
	surface.index()
	var cloth := surface.commit()
	var dye := _shader(CLOTH_SHADER)
	for x in [-3.88, 3.88]:
		var p := Vector3(x, 0, -1.69)
		F.taper(self, p + Vector3.UP * .347, p + Vector3.UP * 2.636, .045, .027, '443335')
		F.taper(self, p + Vector3.UP * .389, p + Vector3.UP * .53, .058, .047, BRONZE)
		var bar := p + Vector3(0, 2.49, .113)
		F.taper(self, bar - Vector3.RIGHT*.424, bar + Vector3.RIGHT*.424, .019, .019, BRONZE)
		F.round_part(self, p + Vector3.UP * 2.658, Vector3(.058, .09, .058), BRONZE)
		var flag := _mesh(cloth, bar + Vector3(0, -.035, .012), dye, false)
		flag.extra_cull_margin = .19
		for s in [-.29, .29]:
			F.box(self, bar + Vector3(s, -.021, .014), Vector3(.039, .083, .025), 'a68458')

func _process(dt: float) -> void:
	elapsed += dt
	for j in lamps.size():
		var lamp := lamps[j]
		var t := elapsed * 7.5 + lamp.position.x * 1.5
		lamp.light_energy = 1.84 + .16 * sin(t) + .09 * sin(t * 1.73)
		for k in 6:
			var age := fposmod(elapsed * (.34 + .024*k) + k*.383 + j*.271, 1.0)
			var fade := smoothstep(0.0, .18, age) * (1.0 - smoothstep(.44, 1.0, age))
			var size := maxf(.001, (.008 + .002*(k % 3)) * fade)
			var p := lamp.position + Vector3(age * (.17 + .026*k) + .041*sin(t*.4 + k)*age,
				.11 + age*.7, -.03 + age*.09)
			embers.set_instance_transform(j*6+k, Transform3D(Basis.from_scale(Vector3(size, size*1.4, 1)), p))
			embers.set_instance_color(j*6+k, Color(1, .32 + .44*fade, .11 + .16*fade))
