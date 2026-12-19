shader_type spatial;
render_mode unshaded;

varying vec3 rock;
varying vec3 facing;

void vertex() {
	rock = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	// Authored alpine silhouettes, refracted independently by the cut of each facet.
	vec3 ray = reflect(normalize(rock - CAMERA_POSITION_WORLD), normalize(facing));
	float bearing = ray.x - ray.z * .42;
	float skyline = -.19 + .18 * abs(sin(5.2 * bearing)) + .07 * abs(sin(13.0 * bearing));
	float peak = smoothstep(-.046, .020, ray.y - skyline);
	vec3 low = COLOR.rgb * vec3(.36, .51, .65);
	vec3 high = COLOR.rgb * vec3(.87, 1.02, 1.0);
	float frost = pow(.5+.5*sin(rock.x * 29.0 - rock.y * 18.0 + sin(rock.y * 9.0)), 19.0) * .032;
	float amber = exp(-29.0*abs(ray.y - .23)) * exp(-6.0*abs(bearing - .31));
	// The large rescue mirror remembers the loom: two posts, treadle, and faint golden warp.
	vec2 uv = vec2(rock.x + 5.65, rock.y - 1.35) + ray.xy*.16;
	float posts = (1.0-smoothstep(.04,.081,abs(abs(uv.x)-.71))) * step(-.78,uv.y) * step(uv.y,.82);
	float treadle = (1.0-smoothstep(.048,.089,abs(uv.y+.50+uv.x*.082))) * step(abs(uv.x),.76);
	float threads = smoothstep(.78,.89,cos(uv.x * 98.0)) * step(abs(uv.x),.59) * step(-.36,uv.y) * step(uv.y,.65);
	float wood = COLOR.a * max(posts,treadle) * .38;
	ALBEDO = mix(mix(low, high, peak), vec3(.45,.32,.24), wood) + frost + vec3(.69,.39,.14)*amber
		+ vec3(.18,.13,.057) * threads * COLOR.a;
}
