shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
varying vec3 world;
void vertex() { world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment() {
	vec2 q=UV*2.0-1.0;
	float rim=max(0.0,1.0-dot(q,q));
	float breeze=sin(world.x*0.61+world.z*0.54+TIME*0.37);
	float layers=sin(world.x*1.24-world.z*0.42-TIME*0.29+breeze);
	ALBEDO=OUTPUT_IS_SRGB ? COLOR.rgb : pow(max(COLOR.rgb,vec3(0.0)),vec3(2.2));
	ALPHA=rim*rim*(0.133+0.049*breeze+0.031*layers);
}
