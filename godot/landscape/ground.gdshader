shader_type spatial;
render_mode specular_disabled, diffuse_burley;

uniform sampler2D routes : filter_linear, repeat_disable;
uniform vec2 road_origin = vec2(-33.0, -62.0);
uniform vec2 road_span = vec2(66.0, 76.0);
uniform bool upland = false;
uniform vec4 upland_tint : source_color = vec4(1.0);
// The investigation tracks are painted into the road instead of floating above it.
uniform vec2 clue_ruts = vec2(0.0, -1000.0);

varying vec3 world;
vec3 linear_from_srgb(vec3 rgb) {
	return mix(rgb / 12.92, pow((rgb + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), rgb));
}

vec3 srgb_from_linear(vec3 rgb) {
	return mix(12.92 * rgb, 1.055 * pow(rgb, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), rgb));
}

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz;
	// Layered directional gouache brushwork (two crossed stroke angles + subtle canvas tooth).
	vec2 p_rot = vec2(p.x * 0.82 - p.y * 0.57, p.x * 0.57 + p.y * 0.82);
	float basin = noise(p * 0.125);
	float dapple = noise(p * 0.30 + vec2(basin * 1.2, -basin * 0.7));
	float stroke_a = noise(p_rot * vec2(2.4, 0.85));
	float stroke_b = noise(p * vec2(0.95, 2.85) + vec2(stroke_a * 0.42));
	float brush = mix(stroke_a, stroke_b, 0.46);
	float grain = noise(p * 11.0 + vec2(stroke_b * 0.9));

	float north = smoothstep(23.0, 51.0, -p.y);
	float moor = smoothstep(43.0, 51.5, -p.y);
	float veins = noise(p * vec2(0.27, 0.83) + vec2(brush * 0.75));

	// Lush Carpathian meadow: mossy emerald hollows to warm sunlit olive-gold swells.
	vec3 meadow_deep = vec3(0.088, 0.156, 0.114);
	vec3 meadow_warm = vec3(0.238, 0.264, 0.122);
	vec3 meadow_gold = vec3(0.305, 0.276, 0.140);
	vec3 meadow = mix(meadow_deep, meadow_warm, smoothstep(0.16, 0.84, basin));
	meadow = mix(meadow, meadow_gold, smoothstep(0.52, 0.88, dapple) * 0.42);

	// Cool readable northern heath and silvered moor beyond the bronze gate.
	vec3 heath = mix(vec3(0.102, 0.124, 0.180), vec3(0.198, 0.204, 0.272), basin);
	vec3 silver = mix(vec3(0.112, 0.142, 0.194), vec3(0.218, 0.253, 0.291), veins);
	vec3 soil = mix(mix(meadow, heath, north * 0.88), silver, moor * 0.78);

	float dab = smoothstep(0.18, 0.84, brush);
	soil *= 0.82 + 0.25 * dab + 0.08 * (grain - 0.5);

	// Earthy ochre-umber village roads with worn wheel ruts and soft mossy verges.
	vec2 path = texture(routes, (p - road_origin) / road_span).rg;
	float edge = smoothstep(0.05, 0.62, path.r + (brush - 0.5) * 0.26);
	float verge = smoothstep(0.02, 0.28, path.r) * (1.0 - edge);
	soil = mix(soil, soil * vec3(1.09, 1.05, 0.93), verge * 0.42);

	float rut = (1.0 - smoothstep(0.032, 0.135, abs(path.g - 0.47))) * 0.19;
	float crown = (1.0 - smoothstep(0.0, 0.38, path.g)) * 0.08;
	vec3 clay_south = mix(vec3(0.270, 0.205, 0.148), vec3(0.335, 0.260, 0.188), dab);
	vec3 clay_north = mix(vec3(0.205, 0.196, 0.228), vec3(0.258, 0.245, 0.265), dab);
	vec3 clay = mix(clay_south, clay_north, north);
	clay = mix(clay, vec3(0.185, 0.192, 0.242) + vec3(0.048, 0.048, 0.056) * veins, moor * 0.64);
	clay *= (0.88 + 0.14 * stroke_b + 0.07 * grain + crown - rut);

	float gravel = smoothstep(0.72, 0.90, grain) * smoothstep(0.45, 0.78, brush);
	clay += gravel * vec3(0.034, 0.029, 0.022);

	// Investigation wagon wheel tracks painted directly into the road.
	vec2 trail = p - clue_ruts;
	float cut = abs(abs(trail.x + 0.63 - trail.y * 0.081 + (brush - 0.5) * 0.069) - 0.43);
	float visible = 1.0 - smoothstep(2.4, 4.1, abs(trail.y));
	float gouge = (1.0 - smoothstep(0.067, 0.151, cut)) * visible;
	float lip = (1.0 - smoothstep(0.035, 0.071, abs(cut - 0.154))) * visible;
	clay = mix(clay, clay * 0.38, gouge);
	clay += vec3(0.085, 0.060, 0.038) * lip;

	// Damp darkened silt & moss along the cut brook banks.
	float bank_wet = 1.0 - smoothstep(-0.68, -0.02, world.y);
	vec3 base_col = mix(soil, clay, edge);
	base_col = mix(base_col, base_col * vec3(0.58, 0.65, 0.72), bank_wet * 0.62);

	// Both meshes use the same lit road and soil at the join. Fade into the
	// painted upland vertices over the next eight metres of the climb.
	vec3 surface = OUTPUT_IS_SRGB ? srgb_from_linear(base_col) : base_col;
	if (upland) {
		float valley = smoothstep(-41.0, -33.0, p.x);
		vec3 regional = OUTPUT_IS_SRGB ? COLOR.rgb : linear_from_srgb(COLOR.rgb);
		surface = mix(regional * upland_tint.rgb, surface, valley);
	}
	ALBEDO = surface;
	ROUGHNESS = mix(0.96, 0.44, bank_wet * 0.6);
}
