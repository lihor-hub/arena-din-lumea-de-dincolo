shader_type sky;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1,0)), f.x), mix(hash(i + vec2(0,1)), hash(i + vec2(1)), f.x), f.y);
}
void sky() {
	vec3 d = normalize(EYEDIR);
	float elevation = max(d.y, 0.0);
	vec3 sundir = normalize(vec3(-0.49, 0.088, -1.0));
	float against_sun = max(dot(d, sundir), 0.0);
	float twilight = pow(against_sun, 3.2);
	vec3 horizon = mix(vec3(0.315, 0.27, 0.35), vec3(0.79, 0.413, 0.255), twilight);
	vec3 c = mix(horizon, vec3(0.102, 0.092, 0.19), smoothstep(0.01, 0.57, elevation));
	c = mix(c, vec3(0.046, 0.051, 0.12), smoothstep(0.44, 1.0, elevation));
	vec2 clouds = d.xz * (2.4 + 0.32 / (elevation + 0.12));
	float shapes = noise(clouds * vec2(1.3, 5.2) + vec2(d.y * 19.0, 0.0));
	float threads = noise(clouds * vec2(1.8, 8.2) + vec2(d.y * 47.0, 0.0));
	float veil = smoothstep(0.36, 0.80, 0.72 * shapes + 0.28 * threads);
	veil *= smoothstep(0.01, 0.11, elevation) * (1.0 - smoothstep(0.31, 0.65, elevation));
	c = mix(c, mix(vec3(0.14, 0.131, 0.249), vec3(0.49, 0.255, 0.255), twilight), veil * 0.83);
	c += vec3(0.42, 0.17, 0.052) * pow(against_sun, 90.0);
	c = mix(c, vec3(1.0, 0.815, 0.475), smoothstep(0.9988, 0.99915, against_sun));
	COLOR = c;
}
