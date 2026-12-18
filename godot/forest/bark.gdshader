shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
varying vec3 bark;
void vertex() { bark=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment() {
	if (length(VERTEX) < 2.85) { discard; }
	float curl=0.46*sin(bark.y*2.9+bark.z*5.7)+0.21*sin(bark.y*8.6-bark.x*15.0);
	float ribs=sin(bark.x*35.0+bark.z*29.0+curl);
	float scar=smoothstep(0.47,0.93,ribs)*smoothstep(-0.88,0.34,sin(bark.y*8.7+bark.z*7.0));
	float lichen=smoothstep(0.24,0.91,sin(bark.x*13.8+bark.y*26.7)*sin(bark.z*43.0-bark.y*12.3));
	vec3 ink=mix(COLOR.rgb*(0.74+0.25*scar),vec3(0.29,0.33,0.25),lichen*0.23);
	ALBEDO=OUTPUT_IS_SRGB ? ink : pow(max(ink,vec3(0.0)),vec3(2.2));
	ROUGHNESS=1.0;
}
