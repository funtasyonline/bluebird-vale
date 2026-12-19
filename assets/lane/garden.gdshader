shader_type spatial;
render_mode unshaded, cull_disabled;

// Ground colors are authored in sRGB. The project runs in Compatibility.
uniform sampler2D field_noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D cover : repeat_disable, filter_linear_mipmap;
uniform int surface = 0;
// Four shadows, two boots and up to eight feet per creature. Positions
// are measured on the live rig. Project onto the uneven floor itself.
uniform vec4 bodies[4];
uniform vec4 prints[26];
uniform int print_count;

float soft_pool(vec2 delta, vec2 radius) {
	vec2 q = delta/radius;
	return 1.-smoothstep(.045,1.,dot(q,q));
}

float contact_shadow(vec2 uv) {
	vec2 bounds = abs(uv-bodies[0].xy);
	if (bounds.x>3.5 || bounds.y>2.6) return 0.;
	float occlusion = 0.;
	for(int i=0; i<4; ++i) {
		vec2 o = uv-bodies[i].xy;
		float size = bodies[i].z;
		if (abs(o.x)>1.4 || abs(o.y)>.9) continue;
		float broad = soft_pool(o-vec2(.285,-.075)*size,vec2(.866,.486)*size);
		float pool = soft_pool(o,vec2(.547,.372)*size);
		occlusion = max(occlusion, (.418*broad+.337*pool)*bodies[i].w);
	}
	for(int i=0; i<print_count; ++i) {
		vec2 o = uv-prints[i].xy;
		float mark = soft_pool(o,vec2(1.,.96)*prints[i].z);
		occlusion += (1.-occlusion)*.86*mark*prints[i].w;
	}
	return clamp(occlusion,0.,1.);
}
varying vec3 position;
varying vec3 normal;

void vertex() {
	position = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float patch(vec2 uv) {
	return texture(field_noise,uv).r;
}

void fragment() {
	vec2 uv = position.xz;
	float canopy = patch(uv*.043);
	float shadow = texture(cover, vec2(.5)+uv*(21./768.)).r;
	float cloud = patch(uv*.103);
	float coarse = patch(uv*.27);
	float fleck = patch(uv*1.23);
	float sun = smoothstep(.18,.73,.59*canopy+.27*cloud+.14*coarse);
	vec3 tint = COLOR.rgb;
	float facing = dot(normalize(normal), normalize(vec3(-.54,.84,.32)));
	float light = 1.0;
	if(surface == 0) {
		// A broad earth verge breaks into moss before it reaches the grass.
		float v = COLOR.a + (coarse-.5)*.21 + (fleck-.5)*.24;
		vec3 earth = mix(vec3(.51,.378,.241),vec3(.79,.639,.449),coarse);
		vec3 green = mix(vec3(.238,.34,.116),vec3(.635,.681,.264),cloud*.61+coarse*.39);
		tint = mix(earth,green,smoothstep(.207,.65,v)+.53*smoothstep(.6,.84,coarse*.62+.38*fleck)*(1.-smoothstep(.2,.59,v)));
		float moss = smoothstep(.50,.74,mix(coarse,patch(uv*2.1),.46));
		tint = mix(tint,vec3(.569,.592,.216),.74*moss*(1.-smoothstep(.28,.51,v)));
		light = .76+.17*fleck+.16*coarse+.101*facing;
	} else if(surface == 1) {
		// Limestone. Shadow the rolled edge and retain the hand-set face colors.
		float grain = patch(uv*3.0);
		// Thin mineral deposits break up the center, warm chips catch the rim.
		float vein = patch(uv*vec2(1.83,3.22)+vec2(.118*fleck,.043*coarse));
		float chalk = smoothstep(.62,.84,vein+.074*grain);
		float wear = smoothstep(.41,.78,fleck*.5+grain*.5);
		tint = mix(tint,vec3(1.,.933,.838),.36*chalk+.20*wear);
		tint *= 1.-.12*(1.-smoothstep(.196,.377,grain))*fleck;
		light = (.764 + .283*smoothstep(-.24,.91,facing))*(.675 + .161*coarse+.263*fleck+.167*grain);
	} else if(surface == 2) {
		light = .83+.27*cloud+.12*coarse+.076*abs(facing);
	} else if(surface == 3) {
		light = 1.+.17*abs(facing);
	} else if(surface == 4) {
		light = .68+.37*smoothstep(-.48,.92,facing)+.098*fleck;
	} else {
		// Grain runs across the deck planks and along the rails.
		float grain = patch(mix(vec2(position.x*.29,position.y*3.6),
			uv*vec2(3.2,.36),abs(normal.y)));
		light = (.73+.356*smoothstep(-.57,.98,facing))*(.848+.192*grain+.105*coarse);
	}
	vec3 skylight = mix(vec3(.828,.837,.854),vec3(1.119,1.063,.97),sun);
	vec3 shade = mix(vec3(1.),vec3(.535,.55,.60),shadow*(.84+.29*cloud));
	vec3 painted = tint * skylight * light * shade;
	float ground = contact_shadow(uv);
	ALBEDO = mix(painted,painted*vec3(.32,.282,.313),ground);
}
