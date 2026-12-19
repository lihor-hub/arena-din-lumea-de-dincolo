shader_type spatial;
render_mode cull_disabled, unshaded;

void vertex() {
	float loose = COLOR.r;
	float gust = COLOR.g;
	float phase = TIME * (1.4 + gust) - loose * 6.3 + gust * 5.0;
	VERTEX.z += loose * gust * .23 * sin(phase);
	VERTEX.y += loose * gust * .16 * sin(phase + 2.0);
}

void fragment() {
	float hem = 1.0-smoothstep(.04,.08,min(UV.y,1.0-UV.y));
	float braid = (1.0-smoothstep(.047,.083,abs(UV.x-.63))) * step(.23,UV.y) * step(UV.y,.77);
	float cross_stitch = step(.67,UV.x) * (1.0-smoothstep(.011,.041,abs(UV.y-.5)));
	ALBEDO = mix(vec3(.39,.17,.13),vec3(.69,.61,.43),max(hem,max(braid,cross_stitch)));
}
