shader_type spatial;
render_mode unshaded, cull_disabled;

// Each triangle's vertex alpha selects a finish. The entire tree stays opaque.
varying vec3 local_pos;
varying vec3 facing;

void vertex() {
	local_pos = VERTEX;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	float key = dot(normalize(facing), normalize(vec3(-.55,.85,.42)));
	vec3 paint = COLOR.rgb;
	if (COLOR.a > .9) {
		float knot = UV.y*14.+sin(UV.x*4. + UV.y*3.);
		float bend = sin(knot)*.55+sin(5.*UV.y+UV.x*3.)*1.8;
		float grain = 1.0-smoothstep(.04,.24,fwidth(UV.x));
		float bark = (sin(8.*UV.x + bend) + .49*sin(16.*UV.x + bend*2.4))*grain;
		float speck = sin(16.*UV.x+7.*UV.y)*cos(knot*2.2)+.66*cos(UV.x*23.-knot);
		speck *= grain;
		float gleam = smoothstep(-.24, .94, key+.24*bark+.24*speck);
		paint = mix(vec3(.215,.15,.154),vec3(.58,.418,.282),gleam);
		paint *= .93+.1*bark+.11*speck;
		paint += vec3(.11,.104,.063)*smoothstep(.81,1.6,speck+key*.32);
		float moss = 1.-smoothstep(.0,.47,local_pos.y);
		paint = mix(paint,vec3(.34,.38,.135),moss*smoothstep(-.22,1.,speck+key));
	} else if (COLOR.a > .55) {
		vec3 p = local_pos * 38.;
		float dabs = sin(p.x + sin(p.z)) * cos(p.z + p.y) + .6*cos(p.x*1.7-p.z);
		float sun = smoothstep(-.22,.99,key + .23*dabs);
		paint *= mix(vec3(.71,.67,.78), vec3(1.02,.97,.92),sun);
	} else if (COLOR.a > .2) {
		paint *= .84 + .215*key + .08*UV.y;
	} else {
		float r = length(UV);
		paint = mix(vec3(.89,.35,.41),paint,smoothstep(.06,.59,r));
		paint = mix(vec3(1.,.85,.47),paint,smoothstep(.1,.17,r));
		paint *= .87+.26*key;
	}
	ALBEDO = paint;
}
