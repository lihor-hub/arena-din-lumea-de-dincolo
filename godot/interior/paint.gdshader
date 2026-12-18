shader_type spatial;
// Painterly surface: layered world-space value noise, optional plank/stripe banding.
uniform vec4 tint : source_color = vec4(.6,.5,.4,1.);
uniform vec4 tint2 : source_color = vec4(.4,.3,.25,1.);
uniform float grain = .35;
uniform float scale = 2.0;
uniform float stripes = 0.0;      // bands per metre (0 = none)
uniform vec3 stripe_axis = vec3(1.,0.,0.);
uniform vec4 stripe_color : source_color = vec4(.7,.1,.12,1.);
uniform float stripe_mix = 0.0;
uniform float rough = .85;
uniform vec4 glow : source_color = vec4(0.);
varying vec3 wp;
float h(vec3 p){ return fract(sin(dot(p, vec3(127.1,311.7,74.7)))*43758.5453); }
float n(vec3 p){
	vec3 i = floor(p); vec3 f = fract(p); f = f*f*(3.-2.*f);
	return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),
		mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz; }
void fragment(){
	float a = n(wp*scale)*.55 + n(wp*scale*2.7+3.1)*.3 + n(wp*scale*7.3)*.15;
	vec3 c = mix(tint2.rgb, tint.rgb, smoothstep(.5-grain, .5+grain, a));
	if (stripes > 0.){
		float t = dot(wp, normalize(stripe_axis))*stripes;
		float band = fract(t);
		// plank seams or woven bands
		c *= mix(1., .72, smoothstep(.93,1.,band) * (1.-stripe_mix));
		float weave = step(.55, fract(t*.5)) * step(.2, band) * step(band, .8);
		c = mix(c, stripe_color.rgb * (.85+.3*a), weave*stripe_mix);
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	EMISSION = glow.rgb * glow.a * (.75 + .5*a);
}
