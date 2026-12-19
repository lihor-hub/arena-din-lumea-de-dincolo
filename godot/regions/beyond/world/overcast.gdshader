shader_type sky;

void sky() {
	vec3 d = normalize(EYEDIR);
	float rise = smoothstep(-0.02, 0.79, d.y);
	vec3 night = mix(vec3(0.255, 0.361, 0.40), vec3(0.036, 0.076, 0.132), rise);
	float band = d.y + sin(d.x * 5.2 + d.z * 2.4) * 0.017;
	float cloud = sin(band * 46.0 + 1.1 * sin(d.x * 13.0 + d.z * 11.0));
	cloud = smoothstep(0.10, 0.82, cloud) * smoothstep(0.02, 0.16, d.y) * (1.0 - smoothstep(0.2, 0.49, d.y));
	float warmth = pow(max(dot(d, normalize(vec3(0.13, 0.07, -1.0))), 0.0), 8.0);
	COLOR = night + cloud * vec3(0.025, 0.047, 0.06) + warmth * vec3(0.34, 0.17, 0.083);
}
