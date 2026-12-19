shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

uniform vec4 deep : source_color = vec4(.19, .35, .35, 1.0);
uniform vec4 sky_reflection : source_color = vec4(.55, .65, .60, 1.0);
uniform float flow = 0.9;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += .015 * sin(world.x*3.1 + world.z*2.7 + TIME*1.1);
}

void fragment() {
	vec2 uv = world.xz;
	float t = TIME*flow;
	float w = sin(uv.y*8.6 + sin(uv.x*1.65-t)*1.12 + t*1.9);
	float w2 = sin(uv.y*18.0 + uv.x*3.0 - t*.93 + sin(uv.x*2.9 +t)*.62);
	float st = sin(uv.x*1.95 -t + sin(uv.y*3.0)*.91);
	float glint = smoothstep(.60, .98, w) * smoothstep(.12, .98, st*.69 + w2*.31);
	float fresnel = pow(1.0-max(0.0, dot(NORMAL,VIEW)), 2.5);
	float silt = sin(uv.y*.46 + sin(uv.x*.18)*.9);
	ALBEDO = mix(deep.rgb, sky_reflection.rgb, clamp(.11 + fresnel*.65 + glint*.30 + silt*.09, 0.0, 1.0));
	ROUGHNESS = .47 - glint*.16;
	SPECULAR = .54;
}
