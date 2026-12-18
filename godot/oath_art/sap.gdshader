shader_type spatial;
render_mode cull_disabled;

uniform float pulse_speed = 2.4;
uniform float flow_speed = 0.55;
uniform float is_pool = 0.0;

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

void fragment() {
	float beat = pow(0.5 + 0.5 * sin(TIME * pulse_speed), 2.0);
	float flow = noise(vec2(UV.x * 5.0, UV.y * 8.0 - TIME * flow_speed));
	float bead = smoothstep(0.42, 0.88, sin(UV.y * 14.0 - TIME * (flow_speed * 4.2) + flow * 3.2) * 0.5 + 0.5);

	float edge = 1.0;
	if (is_pool > 0.5) {
		vec2 q = UV - vec2(0.5);
		float n_edge = noise(UV * 6.5 + vec2(1.7, -2.3)) * 0.14;
		edge = 1.0 - smoothstep(0.24, 0.46, length(q) - n_edge);
	}

	vec3 deep_clot = vec3(0.14, 0.008, 0.012);
	vec3 crimson = vec3(0.46, 0.018, 0.024);
	vec3 pulse_vein = vec3(0.78, 0.055, 0.042);

	float vein = clamp(flow * 0.60 + bead * 0.50, 0.0, 1.0);
	vec3 col = mix(deep_clot, crimson, vein);
	col = mix(col, pulse_vein, bead * (0.25 + 0.48 * beat));

	ALBEDO = col;
	ROUGHNESS = mix(0.20, 0.06, vein);
	SPECULAR = 0.85;
	EMISSION = mix(vec3(0.14, 0.006, 0.008), vec3(0.72, 0.045, 0.032), vein * (0.32 + 0.68 * beat)) * (0.55 + 0.65 * beat) * edge;
	ALPHA = clamp(edge * (0.90 + 0.10 * vein), 0.0, 1.0);
}
