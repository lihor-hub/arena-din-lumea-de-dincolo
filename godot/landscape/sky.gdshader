shader_type sky;
uniform float midnight = 0.0;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.52;
	mat2 rot = mat2(vec2(0.84, 0.54), vec2(-0.54, 0.84));
	for (int i = 0; i < 3; i++) {
		v += a * noise(p);
		p = rot * p * 2.07 + vec2(17.3, 9.1);
		a *= 0.48;
	}
	return v;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float elev = max(d.y, 0.0);
	// Low Carpathian dusk sun in the northwest, aligned with the warm key light.
	vec3 sundir = normalize(vec3(-0.48, 0.155, -0.86));
	float sun_dot = max(dot(d, sundir), 0.0);
	float twilight = pow(sun_dot, 2.3);
	float sunset_band = exp(-elev * 5.0);

	// Four-stop painterly twilight sky: apricot horizon -> dusty rose -> twilight slate -> deep indigo zenith.
	vec3 horizon_cool = vec3(0.33, 0.29, 0.43);
	vec3 horizon_warm = vec3(0.92, 0.52, 0.28);
	vec3 horizon = mix(horizon_cool, horizon_warm, clamp(twilight * 1.12 + 0.14, 0.0, 1.0));
	vec3 mid_sky = mix(vec3(0.14, 0.15, 0.28), vec3(0.40, 0.23, 0.31), pow(sun_dot, 2.8) * 0.68);
	vec3 zenith = vec3(0.055, 0.068, 0.16);

	vec3 c = mix(horizon, mid_sky, smoothstep(0.0, 0.36, elev));
	c = mix(c, zenith, smoothstep(0.28, 0.92, elev));
	c += vec3(0.38, 0.18, 0.08) * sunset_band * pow(sun_dot, 1.9) * 0.48;

	// Sculpted painterly cloud decks with sunlit gold rims and twilight plum undersides.
	vec2 plane_uv = d.xz / (elev + 0.19);
	float drift = TIME * 0.005;
	vec2 warp = vec2(fbm(plane_uv * 0.60 + vec2(drift, 0.0)), fbm(plane_uv * 0.60 + vec2(4.2, -drift * 0.5)));
	float deck = fbm(plane_uv * vec2(0.85, 1.55) + warp * 0.62 + vec2(drift * 1.2, 0.0));
	float deck_sun = fbm(plane_uv * vec2(0.85, 1.55) + warp * 0.62 + vec2(drift * 1.2, 0.0) + sundir.xz * 0.20);
	float cloud_mask = smoothstep(0.38, 0.72, deck);
	float cloud_band = smoothstep(0.03, 0.14, elev) * (1.0 - smoothstep(0.38, 0.78, elev));
	cloud_mask *= cloud_band;

	float rim_lit = clamp((deck - deck_sun) * 4.2 + 0.34, 0.0, 1.0) * (0.30 + 0.70 * pow(sun_dot, 1.5));
	vec3 cloud_shadow = mix(vec3(0.15, 0.14, 0.26), vec3(0.31, 0.20, 0.29), twilight);
	vec3 cloud_gold = mix(vec3(0.58, 0.38, 0.41), vec3(1.00, 0.66, 0.38), pow(sun_dot, 1.4));
	vec3 cloud_col = mix(cloud_shadow, cloud_gold, rim_lit);
	c = mix(c, cloud_col, cloud_mask * 0.84);

	// Sweeping high brushstroke cirrus wisps.
	float cirrus = fbm(plane_uv * vec2(0.42, 2.5) + vec2(warp.x * 0.85 + drift * 1.8, 1.7));
	float wisp = smoothstep(0.54, 0.82, cirrus) * smoothstep(0.14, 0.34, elev) * (1.0 - smoothstep(0.56, 0.86, elev));
	vec3 wisp_col = mix(vec3(0.28, 0.26, 0.42), vec3(0.88, 0.56, 0.36), pow(sun_dot, 1.7));
	c = mix(c, wisp_col, wisp * 0.38);

	// Refined golden solar aureole and crisp setting sun disc.
	c += vec3(0.42, 0.20, 0.07) * pow(sun_dot, 24.0) * 0.48;
	c += vec3(0.58, 0.36, 0.15) * pow(sun_dot, 120.0);
	c = mix(c, vec3(1.12, 0.90, 0.58), smoothstep(0.99905, 0.99945, sun_dot));

	// Faint evening stars high in the cool zenith.
	if (elev > 0.34) {
		vec2 cell = floor(d.xz * 260.0);
		float s = hash(cell);
		float star = smoothstep(0.9968, 0.9995, s) * smoothstep(0.36, 0.78, elev) * (1.0 - cloud_mask) * (1.0 - twilight);
		c += vec3(0.78, 0.85, 1.0) * star * 0.50;
	}

	float below = smoothstep(0.02, -0.18, d.y);
	c = mix(c, vec3(0.12, 0.13, 0.20), below);

	vec3 night = vec3(.022, .035, .098) + vec3(.19, .23, .36) * exp(-elev * 7.0);
	night += vec3(.045, .078, .14) * cloud_mask;
	float moon = max(dot(d, normalize(vec3(.21, .24, -.97))), 0.0);
	night += vec3(.48, .71, .95) * (smoothstep(.9988, .9991, moon) + .36 * pow(moon, 146.0));
	COLOR = mix(c, night, midnight);
}
