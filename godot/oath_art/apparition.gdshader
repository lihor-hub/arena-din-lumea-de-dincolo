shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform float ripple_period = 2.4;

varying vec3 v_local;

void vertex() {
	v_local = VERTEX;
	// Subtle watery reflection shimmer across the spectral bell
	float shimmer = sin(VERTEX.y * 12.0 - TIME * 3.1) * 0.006;
	VERTEX.x += shimmer;
	VERTEX.z += cos(VERTEX.y * 10.0 - TIME * 2.6) * 0.005;
}

void fragment() {
	float fresnel = pow(1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 1.65);
	float scan = 0.80 + 0.20 * sin(v_local.y * 28.0 - TIME * 3.8);

	// Jagged glowing fracture crack splitting the bronze bell wall, flaring on each drop pulse.
	float drop_flare = pow(max(0.0, 1.0 - fract(TIME / ripple_period) * 1.45), 1.6);
	float zigzag = 0.028 * sin(v_local.y * 22.0) + 0.014 * cos(v_local.y * 49.0);
	float front_side = smoothstep(-0.02, 0.08, v_local.z);
	float crack_dist = abs(v_local.x - zigzag);
	float crack_span = smoothstep(-0.34, -0.22, v_local.y) * (1.0 - smoothstep(0.16, 0.30, v_local.y));
	float crack = (1.0 - smoothstep(0.008, 0.036, crack_dist)) * front_side * crack_span;

	vec3 spectral_bronze = vec3(0.84, 0.68, 0.40);
	vec3 spirit_aqua = vec3(0.50, 0.88, 0.98);
	vec3 crack_fire = vec3(1.55, 0.24, 0.14);

	vec3 col = mix(spectral_bronze, spirit_aqua, fresnel * 0.62) * scan;
	col = mix(col, crack_fire * (1.0 + 0.85 * drop_flare), crack);

	ALBEDO = col * (0.95 + 0.22 * fresnel);
	ALPHA = clamp(0.32 + 0.56 * fresnel + crack * 0.55, 0.0, 0.96);
}
