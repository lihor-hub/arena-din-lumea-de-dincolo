shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 zenith : source_color;
uniform vec4 horizon : source_color;
uniform vec4 distant : source_color;
uniform vec4 near_ridge : source_color;
uniform vec4 disc_color : source_color;
uniform vec2 disc_at = vec2(0.61, 0.39);
uniform float disc_size = 0.047;
uniform float crags = 0.6;
uniform float clouds = 0.45;
uniform float stars = 0.1;

float hash(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float noise(float x) {
	float f = fract(x);
	return mix(hash(floor(x)), hash(floor(x) + 1.0), f * f * (3.0 - 2.0 * f));
}
float range_mask(vec2 uv, float seed, float baseline, float amplitude) {
	float x = uv.x + seed;
	float broad = noise(x * 13.0) * 0.69 + noise(x * 44.0) * 0.24;
	float spike = abs(fract(x * 30.0) - 0.5) * 0.7 + 0.5 * noise(x * 87.0);
	float edge = baseline - amplitude * mix(broad, spike, crags);
	return smoothstep(edge - 0.001, edge + 0.004, uv.y);
}
void fragment() {
	vec2 uv = UV;
	vec2 d = (uv - disc_at) * vec2(2.2, 1.0);
	float radius = length(d);
	vec3 color = mix(zenith.rgb, horizon.rgb, smoothstep(0.23, 0.65, uv.y));
	color = mix(color, disc_color.rgb, exp(-radius * 10.0) * 0.43);
	float grain = noise(uv.x * 139.0) * noise(uv.y * 257.0);
	color = mix(color, disc_color.rgb * (0.89 + 0.11 * grain),
		(1.0 - smoothstep(disc_size - 0.001, disc_size + 0.001, radius)) * 0.95);
	vec2 cell = uv * vec2(137.0, 62.0);
	float seed = dot(floor(cell), vec2(71.0, 47.0));
	vec2 star_pos = 0.25 + 0.5 * vec2(hash(seed + 12.0), hash(seed + 6.0));
	float twinkle = 0.74 + 0.26 * cos(seed + TIME * 0.64);
	float star = (1.0 - smoothstep(0.02, 0.10, length(fract(cell) - star_pos))) * step(0.83, hash(seed));
	color = mix(color, disc_color.rgb, star * twinkle * stars * (1.0 - smoothstep(0.37, 0.54, uv.y)));
	float x = uv.x + TIME * 0.0012;
	float streaks = 0.0;
	for (int i = 0; i < 5; i++) {
		float offset = float(i) * 4.12;
		float y = 0.34 + float(i) * 0.067;
		float p = x + offset;
		float bend = (noise(p * 9.0) - 0.5) * 0.054 + (noise(p * 31.0) - 0.5) * 0.032;
		float width = 0.005 + 0.013 * noise(p * 12.0);
		float strip = 1.0 - smoothstep(width * 0.11, width, abs(uv.y - y + bend));
		streaks += strip * pow(noise(p * 10.0), 1.4) * 0.62;
	}
	color = mix(color, mix(horizon.rgb, disc_color.rgb, 0.38), streaks * clouds);
	color = mix(color, distant.rgb, range_mask(uv, 1.4, 0.677, 0.179));
	color = mix(color, near_ridge.rgb, range_mask(uv, 2.5, 0.723, 0.146));
	float haze = exp(-abs(uv.y - 0.646 + 0.017 * sin(uv.x * 19.0)) * 42.0);
	color = mix(color, horizon.rgb, haze * 0.37 * clouds);
	ALBEDO = color * (0.98 + 0.04 * grain);
}
