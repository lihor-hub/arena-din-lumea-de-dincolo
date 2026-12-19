shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix;

void vertex() {
	float phase = TIME * 0.81 + COLOR.r * 19.0;
	VERTEX.y += cos(phase) * 0.18;
	VERTEX.x += sin(phase * 0.5) * 0.25;
}

void fragment() {
	float aim = smoothstep(0.1, 0.47, abs(NORMAL.z));
	ALBEDO = vec3(0.44, 0.67, 0.72);
	ALPHA = COLOR.a * (0.25 + 0.75 * aim);
}
