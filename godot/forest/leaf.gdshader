shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
varying vec3 world;
void vertex() {
	vec2 p=MODEL_MATRIX[3].xz;
	float t=TIME*1.72+p.x*0.39+p.y*0.28;
	float tip=0.16+0.84*smoothstep(-0.2,0.52,VERTEX.y);
	VERTEX.x+=sin(t+VERTEX.y*2.7)*tip*0.051;
	VERTEX.z+=cos(t*0.73+VERTEX.x*3.4)*tip*0.026;
	world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment() {
	// Let the camera pass under low boughs without filling the view with leaves.
	if (length(VERTEX) < 1.65) { discard; }
	float stipple=sin(world.x*14.53+sin(world.z*13.9))*cos(world.z*16.07+world.y*21.1);
	float wash=sin(world.x*3.17+world.z*2.01)*sin(world.y*3.92-world.z*1.71);
	float veins=smoothstep(0.19,0.84,stipple*0.68+0.32*wash);
	vec3 glaze=mix(vec3(0.82,0.95,1.03),vec3(1.29,1.21,0.86),veins);
	vec3 ink=COLOR.rgb*(0.82+0.13*wash)*glaze;
	ALBEDO=OUTPUT_IS_SRGB ? ink : pow(max(ink,vec3(0.0)),vec3(2.2));
	ROUGHNESS=0.94;
}
