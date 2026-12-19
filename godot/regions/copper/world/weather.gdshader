shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 vapor : source_color = vec4(.80,.75,.66,.23);
uniform float drift = .11;

void fragment() {
	vec2 uv=UV*2.0-1.0;
	float envelope = 1.0-smoothstep(.03, 1.0, dot(uv, uv));
	float t = TIME*drift;
	float bands = sin(uv.x*10.0 + uv.y*7.0 - t) * sin(uv.x*4.0 - uv.y*8.0 - t*.43);
	ALBEDO = vapor.rgb;
	ALPHA = envelope*envelope*vapor.a*(.78+.22*bands);
}
