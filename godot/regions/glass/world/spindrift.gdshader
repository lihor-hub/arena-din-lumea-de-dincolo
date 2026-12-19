shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

void vertex() {
	float phase = TIME * 1.15 + COLOR.r * 6.28318;
	VERTEX.x += sin(phase) * 1.5;
	VERTEX.y += cos(phase + UV.x * 2.0) * .14;
}

void fragment() {
	float phase = TIME * 1.15 + COLOR.r * 6.28318;
	float veil = sin(UV.x * 3.14159) * sin(UV.y * 3.14159);
	ALBEDO = vec3(.73,.84,.93);
	ALPHA = .25 * veil * pow(max(0.0,cos(phase)), 1.6);
}
