shader_type spatial;
render_mode cull_disabled;

uniform vec4 cloth : source_color;
uniform float breeze;
uniform bool shoulder_mantle = false;
uniform bool quiver = false;
uniform float cloth_time;
uniform vec3 hem_motion;

// UV.y = 0 is sewn down across the shoulder line. Shape the rest around the back.
vec3 mantle_point(vec2 uv) {
	float across = uv.x * 2.0 - 1.0;
	float t = uv.y;
	float free_hem = t * t;
	float opening = smoothstep(0.0, 0.47, t);
	float hem = 0.76 + 0.065 * across - 0.028 * across * across;
	float folds = sin(across * 9.5 + 2.0 * t);
	float ripple = sin(across * 4.0 - 7.0 * t + cloth_time * 2.8);
	float back = 0.115 + 0.022 * across * across + 0.205 * opening;
	float shoulder_y = 0.624 - 0.120 * across * across;
	float lateral = across * mix(0.195, 0.216, t);
	if (quiver) {
		// Cut back the upper corner beside the quiver mouth. The lower cloth
		// flares outside the case, where it has room to follow the gait.
		float flare = smoothstep(0.20, 0.64, t);
		lateral = mix(-0.211, mix(-0.063, 0.175, flare), uv.x);
		float seam = mix(-0.211, -0.063, uv.x) / 0.211;
		shoulder_y = 0.624 - 0.120 * seam * seam;
		back += 0.136 * smoothstep(0.015, 0.34, t);
		hem -= 0.090;
	}
	return vec3(
		-back - (hem_motion.x + 0.014 * ripple) * free_hem - folds * opening * 0.016,
		shoulder_y - t * hem + hem_motion.y * free_hem,
		lateral + hem_motion.z * free_hem + 0.013 * ripple * free_hem
	);
}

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
	if (shoulder_mantle) {
		VERTEX = mantle_point(UV);
		vec3 across_cloth = mantle_point(UV + vec2(0.002, 0.0)) - VERTEX;
		vec3 down_cloth = mantle_point(UV + vec2(0.0, 0.002)) - VERTEX;
		NORMAL = normalize(cross(down_cloth, across_cloth));
	}
}

void fragment() {
	float folds = sin(UV.x * 17.0 + 1.6 * UV.y + 0.75 * sin(UV.y*4.2 - TIME*4.1));
	float hem = step(0.82, UV.y) - step(0.85, UV.y);
	float fringe = step(0.94, UV.y);
	vec3 color = cloth.rgb * (0.51 + 0.31 * smoothstep(-0.25, 0.15, folds) + 0.32 * max(0.0, folds));
	if (shoulder_mantle) {
		folds = sin((UV.x * 2.0 - 1.0) * 9.5 + UV.y * 2.0);
		color = cloth.rgb * (0.86 + 0.14 * folds * UV.y);
		hem = step(0.927, UV.y) - step(0.953, UV.y);
		fringe = step(0.982, UV.y) * 0.28;
	}
	ALBEDO = mix(color, vec3(0.82, 0.39, 0.11), hem + 0.5 * fringe);
	ROUGHNESS = 0.92;
}
