shader_type spatial;
render_mode specular_disabled, cull_disabled;

uniform bool reversed = false;
varying vec3 world;
varying float f_ripple;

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
	float t = reversed ? -TIME : TIME;

	// Elongated downstream brushstroke currents flowing along the brook channel.
	float flow_a = noise(vec2(p.x * 0.55 - t * 0.52, p.y * 4.4 + sin(p.x * 0.55) * 0.45));
	float flow_b = noise(vec2(p.x * 1.15 - t * 0.96, p.y * 8.2 - flow_a * 0.85));
	float streak = mix(flow_a, flow_b, 0.48);
	float bank = min(UV.y, 1.0 - UV.y);
	float shallow = 1.0 - smoothstep(0.02, 0.25, bank);

	// Carpathian emerald-teal mountain brook transitioning to mossy stone shallows.
	vec3 deep_water = vec3(0.052, 0.148, 0.188);
	vec3 mid_water = vec3(0.095, 0.218, 0.245);
	vec3 bank_tint = vec3(0.145, 0.225, 0.205);
	vec3 water = mix(deep_water, mid_water, smoothstep(0.24, 0.78, streak));
	water = mix(water, bank_tint, shallow * 0.50);

	// Grazing Fresnel reflection of the warm amber-rose sunset and twilight sky.
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.1);
	float sky_swirl = smoothstep(0.32, 0.82, flow_a);
	vec3 sky_reflect = mix(vec3(0.29, 0.35, 0.54), vec3(0.86, 0.52, 0.34), sky_swirl * 0.62);
	water = mix(water, sky_reflect, clamp(fresnel * 0.72 + 0.12, 0.0, 0.78));

	// Slender sunlit riffle streaks and soft foam hugging the stone banks.
	float crest = smoothstep(0.68, 0.88, flow_b) * smoothstep(0.34, 0.76, flow_a);
	float foam = (1.0 - smoothstep(0.015, 0.14, bank)) * smoothstep(0.30, 0.70, flow_b + 0.18 * sin(p.x * 2.0 - t * 1.2));
	vec3 glint_col = mix(vec3(0.52, 0.60, 0.70), vec3(1.00, 0.75, 0.48), fresnel * 0.70 + 0.30);

	ALBEDO = mix(water, vec3(0.66, 0.68, 0.64), foam * 0.58);
	EMISSION = crest * glint_col * 0.36 + foam * vec3(0.12, 0.13, 0.14) * 0.40;
	ROUGHNESS = 0.26;
	f_ripple = crest;
}

void light() {
	float ndl = max(dot(NORMAL, LIGHT), 0.0);
	float wrap = clamp((ndl + 0.25) / 1.25, 0.0, 1.0);
	vec3 h = normalize(LIGHT + VIEW);
	float spec = pow(max(dot(NORMAL, h), 0.0), 26.0) * (0.35 + 0.90 * f_ripple);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * wrap * ATTENUATION * 0.84;
	SPECULAR_LIGHT += LIGHT_COLOR * spec * ATTENUATION * 0.52;
}
