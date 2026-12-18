shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float bend = 0.10 * sin(UV.x * 8.0) + 0.038 * sin(UV.x * 21.0 + 1.0);
	float edge = abs(UV.y - 0.5 - bend);
	float ribbon = 1.0 - smoothstep(0.23, 0.42, edge);
	float ends = smoothstep(0.0, 0.21, UV.x) * (1.0 - smoothstep(0.79, 1.0, UV.x));
	float warp = sin(world.x * 1.52 - TIME * 0.88) * cos(world.y * 4.12);
	float curl = sin(world.y * 14.0 + world.x * 2.71 + warp * 1.8 - TIME * 3.8);
	float glint = smoothstep(0.77, 1.0, curl) * smoothstep(0.08, 0.93, warp);
	float bank = smoothstep(0.15, 0.30, edge) * (0.50 + 0.50 * curl);
	ALBEDO = vec3(0.06, 0.24, 0.34) + vec3(0.31, 0.52, 0.53) * (glint * 0.72 + bank * 0.19);
	ALPHA = ribbon * ends * (0.74 + 0.17 * glint);
}
