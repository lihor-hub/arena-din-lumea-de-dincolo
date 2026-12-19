shader_type canvas_item;

void fragment() {
	vec2 p = (UV - vec2(.5, .47)) * vec2(1.15, 1.0);
	float r = length(p);
	float halo = exp(-7.2 * dot(p, p));
	vec3 dark = vec3(.064, .092, .086);
	vec3 teal = vec3(.243, .333, .284);
	float line = 1.0 - smoothstep(.001, .003, abs(r - .335));
	line += 1.0 - smoothstep(.001, .002, abs(r - .361));
	float angle = atan(p.y, p.x);
	float stitches = smoothstep(.85, .96, cos(angle * 80.0));
	float grain = fract(sin(dot(floor(UV * vec2(690.0, 600.0)), vec2(12.9898, 78.233))) * 43758.5453);
	vec3 color = mix(dark, teal, halo) + (grain - .5) * .023;
	color += vec3(.35, .25, .12) * line * (.16 + stitches * .19);
	COLOR = vec4(color, 1.0);
}
