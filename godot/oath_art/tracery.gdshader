shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec3 core_color : source_color = vec3(1.0, 0.72, 0.18);
uniform vec3 rim_color : source_color = vec3(0.92, 0.34, 0.05);
uniform float intensity = 1.05;
uniform float speed = 1.75;

varying vec3 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Traveling magical pulse rising from the iron nail along the carved bark tracery.
	float wave_a = 0.5 + 0.5 * sin(v_world.y * 3.4 - TIME * speed + sin(v_world.x * 3.8) * 0.6);
	float wave_b = 0.5 + 0.5 * sin(length(v_world.xz) * 2.2 - TIME * (speed * 0.7));
	float surge = 0.56 + 0.44 * pow(mix(wave_a, wave_b, 0.45), 1.5);

	float fres = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	vec3 col = mix(core_color, rim_color, smoothstep(0.12, 0.80, fres));
	ALBEDO = col * surge * intensity;
	ALPHA = clamp(0.82 + 0.18 * surge, 0.0, 1.0);
}
