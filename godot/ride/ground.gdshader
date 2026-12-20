shader_type spatial;
render_mode cull_back, specular_disabled;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 cell = floor(world.xz * 29.0);
	float grain = fract(sin(dot(mod(cell, 8191.0), vec2(83.13, 17.73))) * 43758.5453);
	ALBEDO = COLOR.rgb * mix(0.84, 1.09, grain);
	ROUGHNESS = 0.97;
}
