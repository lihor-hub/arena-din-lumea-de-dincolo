shader_type spatial;
render_mode cull_disabled;

uniform vec4 cloth : source_color;
uniform float breeze;
uniform bool road = false;

void vertex() {
	float t = UV.y;
	float across = UV.x - 0.5;
	float wave = sin(TIME * 4.1 - t * 5.2 + across);
	float width = 0.12 + 0.21 * t;
	float notch = 1.0 - abs(fract(3.0 * UV.x) - 0.5) * 2.0;
	float length = t - 0.10 * notch * pow(t, 12.0);
	VERTEX = vec3(-0.45 * length - across * width - 0.22 * breeze * t,
		-0.77 * length + across * width * 0.65 + (0.075 * wave + 0.19 * breeze) * t,
		0.055 * sin(17.0 * UV.x + wave) * t);
	NORMAL = vec3(0.,0.,1.);
	if (road) {
		VERTEX = vec3(-0.035 - t * (0.13 + breeze * 0.29 + wave * 0.066) + 0.026 * sin(18.0 * UV.x),
			-length * (0.83 - breeze * 0.14), across * (0.40 + 0.23 * length));
		NORMAL = vec3(-1.,0.,0.);
	}
}

void fragment() {
	float folds = sin(UV.x * 17.0 + 1.6 * UV.y + 0.75 * sin(UV.y*4.2 - TIME*4.1));
	float hem = step(0.82, UV.y) - step(0.85, UV.y);
	float fringe = step(0.94, UV.y);
	vec3 color = cloth.rgb * (0.51 + 0.31 * smoothstep(-0.25, 0.15, folds) + 0.32 * max(0.0, folds));
	ALBEDO = mix(color, vec3(0.82, 0.39, 0.11), hem + 0.5 * fringe);
	ROUGHNESS = 0.92;
}
