shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float wave = sin(world.x * 0.53 + world.z * 0.39 + TIME * 0.18)
		+ 0.49 * sin(world.x * 1.33 - world.z * 0.31 + TIME * 0.35);
	float envelope = max(0.0, 1.0 - dot(uv, uv));
	ALBEDO = vec3(0.37, 0.44, 0.58);
	ALPHA = envelope * envelope * (0.09 + 0.043 * wave);
}
