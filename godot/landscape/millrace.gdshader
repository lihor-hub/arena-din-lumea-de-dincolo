shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float warp = sin(world.y * 1.4 + world.x * 2.7 + TIME * 0.91);
	float flakes = sin(world.x * 18.0 + world.y * 6.0 + warp * 1.9 + TIME * 2.34);
	float shine = smoothstep(0.82, 0.99, flakes) * smoothstep(0.25, 0.93, warp);
	float rim = abs(UV.x - 0.5) * 2.0;
	float shallows = smoothstep(0.42, 0.94, rim);
	float foam = smoothstep(0.48, 0.93, rim) * smoothstep(0.63, 1.0, flakes);
	vec3 ink = mix(vec3(0.056, 0.17, 0.185), vec3(0.15, 0.29, 0.276), shallows);
	ALBEDO = ink + shine * vec3(0.23, 0.33, 0.32) + foam * vec3(0.13, 0.19, 0.18);
	ALPHA = (1.0 - smoothstep(0.77, 1.0, rim)) * smoothstep(0.0, 0.11, UV.y) * 0.93;
}
