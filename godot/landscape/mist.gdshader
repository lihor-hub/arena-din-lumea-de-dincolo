shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

varying vec3 world;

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
	vec2 uv = UV * 2.0 - 1.0;
	float edge_x = 1.0 - smoothstep(0.35, 1.0, abs(uv.x));
	float edge_y = 1.0 - smoothstep(0.25, 1.0, abs(uv.y));
	float envelope = edge_x * edge_y;

	vec2 drift_a = world.xz * vec2(0.11, 0.19) + vec2(TIME * 0.028, -TIME * 0.012);
	vec2 drift_b = world.xz * vec2(0.23, 0.31) - vec2(TIME * 0.042, TIME * 0.018);
	float wisp = noise(drift_a) * 0.64 + noise(drift_b) * 0.36;
	float plume = smoothstep(0.24, 0.84, wisp);

	// Warm sunset-rose rim in the northwest valley, cool twilight lavender-blue in shadow.
	float sunset_side = smoothstep(-28.0, 18.0, -world.x * 0.55 - world.z * 0.25);
	vec3 cool_mist = vec3(0.34, 0.38, 0.56);
	vec3 warm_mist = vec3(0.64, 0.47, 0.52);
	ALBEDO = mix(cool_mist, warm_mist, sunset_side * 0.55 + plume * 0.18);
	ALPHA = envelope * envelope * (0.045 + 0.135 * plume);
}
