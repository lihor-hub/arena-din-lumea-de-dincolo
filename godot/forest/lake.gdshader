shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
varying vec2 world;
void vertex() { world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz; }
void fragment() {
	vec2 p=UV*2.0-1.0;
	float edge=length(p);
	float t=TIME*0.67;
	float roll=sin(world.x*2.41-world.y*1.84+t)*sin(world.y*3.16+t*0.77);
	float cap=sin(world.y*18.1+world.x*4.3+roll*2.7-t*2.19);
	float glint=smoothstep(0.79,1.0,cap)*smoothstep(0.27,0.9,roll);
	float bank=smoothstep(0.68,0.97,edge);
	float foam=(smoothstep(0.913,0.96,edge)-smoothstep(0.976,1.0,edge))*(0.46+0.54*roll);
	vec3 ink=mix(vec3(0.078,0.159,0.27),vec3(0.20,0.36,0.36),bank);
	ink+=vec3(0.19,0.27,0.31)*glint+vec3(0.14,0.24,0.20)*foam;
	ALBEDO=ink;
}
