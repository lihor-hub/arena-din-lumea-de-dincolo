uniform float grain_amount : hint_range(0.0, 0.6) = 0.24;
varying vec3 world;

float pigment(vec2 cell) {
	vec3 q = fract(vec3(cell.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Brush dabs cross the painted faces rather than restarting at every triangle.
	vec2 stroke = vec2(dot(world, vec3(2.15, 0.31, 1.71)), dot(world, vec3(-3.51, 4.77, 3.98)));
	vec2 i = floor(stroke);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(stroke));
	float pooled = mix(mix(pigment(i), pigment(i+vec2(1.0, 0.0)), f.x),
		mix(pigment(i+vec2(0.0, 1.0)), pigment(i+vec2(1.0, 1.0)), f.x), f.y);
	vec2 footprint = fwidth(stroke);
	float strength = 1.0 - smoothstep(0.24, 1.0, max(footprint.x, footprint.y));
	ALBEDO = COLOR.rgb * (1.0 + grain_amount * strength * (pooled - 0.5));
	ROUGHNESS = 0.92;
}
