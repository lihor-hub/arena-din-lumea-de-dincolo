shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D routes : filter_linear, repeat_disable;
// The investigation tracks are painted into the road instead of floating above it.
uniform vec2 clue_ruts = vec2(0.0, -1000.0);
varying vec3 world;
float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1,0)), f.x), mix(hash(i + vec2(0,1)), hash(i + vec2(1)), f.x), f.y);
}
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = world.xz;
	float basin = noise(p * 0.135);
	float brush = noise(p * vec2(1.48, 0.85));
	float grain = noise(p * 13.0);
	float north = smoothstep(25.0, 52.0, -p.y);
	vec3 meadow = mix(vec3(0.064, 0.125, 0.099), vec3(0.222, 0.243, 0.104), basin);
	vec3 heath = mix(vec3(0.072, 0.091, 0.128), vec3(0.153, 0.156, 0.204), basin);
	float moor = smoothstep(44.0, 51.5, -p.y);
	float veins = noise(p * vec2(0.27, 0.83) + vec2(brush * 0.7));
	vec3 silver = mix(vec3(0.073, 0.088, 0.151), vec3(0.155, 0.187, 0.221), veins);
	vec3 soil = mix(mix(meadow, heath, north * 0.92), silver, moor * 0.78);
	soil *= 0.68 + 0.52 * brush + 0.13 * grain;
	vec2 path = texture(routes, (p - vec2(-33.0, -62.0)) / vec2(66.0, 76.0)).rg;
	float edge = smoothstep(0.04, 0.63, path.r + (brush - 0.5) * 0.29);
	float rut = (1.0 - smoothstep(0.035, 0.13, abs(path.g - 0.47))) * 0.18;
	vec3 clay = mix(vec3(0.294, 0.203, 0.132), vec3(0.205, 0.189, 0.191), north);
	clay = mix(clay, vec3(0.167, 0.165, 0.201) + vec3(0.046, 0.046, 0.050) * veins, moor * 0.64);
	clay *= 0.77 + 0.35 * brush + 0.11 * grain - rut;
	float gravel = smoothstep(0.69, 0.86, grain) * smoothstep(0.42, 0.69, brush);
	clay += gravel * vec3(0.063, 0.052, 0.034);
	vec2 trail = p - clue_ruts;
	float cut = abs(abs(trail.x + 0.63 - trail.y * 0.081 + (brush - 0.5) * 0.069) - 0.43);
	float visible = 1.0 - smoothstep(2.4, 4.1, abs(trail.y));
	float gouge = (1.0 - smoothstep(0.067, 0.151, cut)) * visible;
	float lip = (1.0 - smoothstep(0.035, 0.071, abs(cut - 0.154))) * visible;
	clay = mix(clay, clay * 0.40, gouge);
	clay += vec3(0.084, 0.057, 0.034) * lip;
	ALBEDO = mix(soil, clay, edge) * (0.60 + 0.40 * smoothstep(-0.74, 0.0, world.y));
	ROUGHNESS = 1.0;
}
