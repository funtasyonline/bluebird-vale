shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform float night;
uniform float twilight;
uniform float sun_side;
uniform vec2 focus;
uniform vec2 lights[8];
uniform int light_count;
varying vec2 ground;

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX,0.,1.)).xy;
}

void fragment() {
	vec3 base = textureLod(scene, SCREEN_UV, 0.).rgb;
	vec2 uv = SCREEN_UV-.5;
	// Preserve the painted luminance under a warm key and blue ambient fill.
	float luma = dot(base, vec3(.23,.67,.10));
	float lit = smoothstep(.22,.9,luma);
	float shafts = sin(ground.x*.012 + ground.y*.007 + TIME*.18)
		* sin(ground.x*.005 - ground.y*.003 - TIME*.14);
	vec3 day = (base-.42)*1.065 + .42;
	day *= mix(vec3(.97,1.,1.06),vec3(1.055,1.02,.97),lit);
	day += vec3(.045,.034,.014)*shafts*lit;
	vec3 dusk = day*vec3(1.095,.78,.70) + vec3(.095,.024,.07);
	dusk += vec3(.18,.08,.02)*lit*(.5+sun_side*uv.x);
	vec3 moon = base*vec3(.35,.46,.72) + vec3(.019,.03,.087);
	moon += lit*lit*vec3(.038,.088,.125);
	vec2 hero = (ground-focus)/vec2(215.,162.);
	float pool = max(0.,1.-dot(hero,hero));
	moon = mix(moon,day*vec3(.79,.84,.99),pool*pool*.8);
	vec3 result = mix(mix(day,dusk,twilight),moon,night);
	float amber = 0.;
	float glow = 0.;
	for(int i=0;i<8;i++) {
		if(i>=light_count) break;
		vec2 d = (ground-lights[i])/vec2(156.,133.);
		float falloff = max(0.,1.-dot(d,d));
		float flicker = .96+.04*sin(TIME*3.4+float(i));
		amber += falloff*falloff*flicker;
		glow += pow(falloff,23.)*flicker;
	}
	result = mix(result,day*vec3(1.13,.91,.65)+vec3(.122,.052,.01),
		min(1.,amber)*max(night,twilight*.53));
	result += glow*max(night,twilight*.49)*vec3(.46,.28,.056);
	result *= 1.-(.18+.22*night)*dot(uv,uv);
	COLOR = vec4(result,1.);
}
