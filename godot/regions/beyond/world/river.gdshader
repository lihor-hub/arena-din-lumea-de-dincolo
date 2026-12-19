shader_type spatial;
render_mode cull_disabled, specular_disabled;

varying vec2 stream;

void vertex() {
	stream = VERTEX.xz;
}

void fragment() {
	vec2 p = stream;
	float drift = TIME * 0.53;
	float crease = sin(p.y * 11.0 + 1.5 * sin(p.x * 1.7 + drift));
	float curl = sin((p.x * 0.59 - drift) + 2.4 * cos(p.y * 4.1 + p.x * 0.29));
	float ripple = smoothstep(0.61, 0.96, crease * curl);
	float bank = smoothstep(1.11, 1.57, abs(p.y + 3.2));
	vec3 deep = mix(vec3(0.064, 0.127, 0.151), vec3(0.134, 0.249, 0.239), bank);
	ALBEDO = deep + ripple * vec3(0.12, 0.175, 0.18);
	ROUGHNESS = 0.72;
	EMISSION = ripple * vec3(0.02, 0.042, 0.057);
}
