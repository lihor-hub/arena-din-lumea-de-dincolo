shader_type spatial;
render_mode world_vertex_coords, unshaded, blend_add, shadows_disabled;
varying float light_phase;
void vertex() {
	float seed=MODEL_MATRIX[3].x*0.91+MODEL_MATRIX[3].z*2.31;
	float t=TIME*0.86+seed;
	VERTEX+=vec3(cos(t*0.88)*0.48,sin(t*1.08)*0.34,sin(t*0.94)*0.41);
	light_phase=0.15+0.85*pow(0.5+0.5*sin(TIME*2.1+seed*3.2),2.0);
}
void fragment() {
	ALBEDO=COLOR.rgb;
	ALPHA=light_phase;
}
