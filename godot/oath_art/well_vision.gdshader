shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform float ripple_period = 2.4;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}

	// Concentric ripples radiating outward from each unseen crimson sap drop.
	float phase = fract(TIME / ripple_period);
	float ring1 = exp(-pow((r - phase * 1.15) * 11.5, 2.0)) * (1.0 - phase);
	float phase2 = fract(phase + 0.5);
	float ring2 = exp(-pow((r - phase2 * 1.15) * 10.5, 2.0)) * (1.0 - phase2) * 0.65;
	float ripples = ring1 + ring2;

	float swirl = sin(r * 18.0 - TIME * 2.4 + atan(p.y, p.x) * 2.0) * 0.5 + 0.5;
	float bell_echo = exp(-pow((r - 0.34) * 5.2, 2.0)) * (0.55 + 0.45 * sin(TIME * 1.9));
	float rim_vignette = smoothstep(1.0, 0.72, r);

	vec3 deep_well = vec3(0.04, 0.09, 0.16);
	vec3 mirror_teal = vec3(0.16, 0.38, 0.48);
	vec3 bronze_glow = vec3(0.95, 0.72, 0.36);
	vec3 sap_crimson = vec3(0.98, 0.22, 0.14);

	vec3 col = mix(deep_well, mirror_teal, (0.35 + 0.45 * swirl) * rim_vignette);
	col += bronze_glow * bell_echo * 0.55;
	col += mix(vec3(0.62, 0.90, 1.0), sap_crimson, smoothstep(0.0, 0.45, 1.0 - r)) * ripples * 0.92;
	// Soft center shimmer directly beneath the bell apparition
	col += vec3(0.85, 0.78, 0.52) * exp(-r * r * 14.0) * (0.45 + 0.35 * sin(TIME * 2.6));

	ALBEDO = col;
	ALPHA = clamp(0.84 + 0.14 * rim_vignette, 0.0, 0.98);
}
