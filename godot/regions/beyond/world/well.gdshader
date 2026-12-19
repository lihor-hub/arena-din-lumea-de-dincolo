shader_type spatial;
render_mode unshaded;

varying vec2 reflection;

float still_house(vec2 p, vec2 offset, float scale) {
	vec2 uv = (p - offset) / scale;
	float roof = 0.26 - abs(uv.x) * 0.86;
	return step(abs(uv.x), 0.26) * step(-0.15, uv.y) * step(uv.y, roof);
}

void vertex() {
	reflection = VERTEX.xz - vec2(-7.72, 10.48);
}

void fragment() {
	vec2 p = reflection;
	p.x *= -1.0;
	p.x += sin(p.y * 22.0 + TIME * 0.73) * 0.020;
	float village = max(still_house(p, vec2(-0.38, 0.09), 1.15), still_house(p, vec2(0.39, 0.08), 0.97));
	float window = step(0.24, abs(p.x)) * step(abs(p.x), 0.45) * step(abs(p.y - 0.08), 0.064);
	float ripple = smoothstep(0.80, 0.96, sin(length(p) * 81.0 - TIME * 1.6));
	float sky = smoothstep(-0.6, 0.43, p.y);
	ALBEDO = mix(vec3(0.16, 0.27, 0.32), vec3(0.35, 0.49, 0.55), sky);
	ALBEDO = mix(ALBEDO, vec3(0.090, 0.13, 0.18), village) + village * window * vec3(0.43, 0.34, 0.21);
	ALBEDO += vec3(0.036, 0.056, 0.081) * ripple;
}
