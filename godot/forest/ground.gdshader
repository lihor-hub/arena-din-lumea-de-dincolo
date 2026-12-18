shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
varying vec3 world;
float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*0.1031);
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float grain(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void vertex() { world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment() {
	vec2 p=world.xz;
	float wash=grain(p*vec2(1.7,1.1));
	float flecks=grain(p*15.0);
	float moss=grain((p+vec2(wash*0.68))*0.49);
	float shade=grain(p*0.48+vec2(TIME*0.021,-TIME*0.011));
	float dapple=smoothstep(0.51,0.78,shade);
	vec3 ink=COLOR.rgb*(0.69+0.17*wash+0.12*flecks+0.20*dapple);
	ink *= mix(vec3(0.79,1.01,1.13),vec3(1.13,1.06,0.82),moss);
	ALBEDO=OUTPUT_IS_SRGB ? ink : pow(max(ink,vec3(0.0)),vec3(2.2));
	ROUGHNESS=1.0;
}
