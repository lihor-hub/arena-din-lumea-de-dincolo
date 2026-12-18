shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = world.xz;
	float warp = sin(p.x * 2.4 - TIME * 1.14) * sin(p.y * 3.8 + p.x * 0.39);
	float wave = sin(p.y * 11.6 + p.x * 2.0 + warp * 1.6 - TIME * 2.9);
	float riffles = smoothstep(0.78, 0.99, wave) * smoothstep(0.25, 0.90, warp);
	float foam = (1.0 - smoothstep(0.025, 0.14, min(UV.y, 1.0 - UV.y))) * smoothstep(-0.3, 0.8, warp);
	float reflectance = smoothstep(0.2, 1.0, sin(p.x * 0.16 + 0.23 * warp));
	ALBEDO = mix(vec3(0.039, 0.134, 0.156), vec3(0.134, 0.177, 0.206), reflectance);
	EMISSION = riffles * mix(vec3(0.055, 0.10, 0.12), vec3(0.23, 0.14, 0.09), reflectance);
	ALBEDO += vec3(0.15, 0.20, 0.20) * (riffles + foam * 0.6);
	ROUGHNESS = 0.6;
}
