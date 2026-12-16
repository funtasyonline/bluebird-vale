shader_type canvas_item;
render_mode blend_add, unshaded;

uniform float phase;
uniform vec4 hue : source_color;
uniform int school;
uniform float strength;
uniform float turn;

float grain(vec2 p) {
	p = fract(p * vec2(123.34,345.45));
	p += dot(p,p+34.345);
	return fract(p.x*p.y);
}

float billow(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(grain(cell),grain(cell+vec2(1.,0.)),f.x),
		mix(grain(cell+vec2(0.,1.)),grain(cell+vec2(1.)),f.x),f.y);
}

void fragment() {
	vec2 p = UV*2.-1.;
	float d = length(p);
	float angle = atan(p.y,p.x+.00001);
	float hit = clamp(phase,0.,1.);
	float fade = smoothstep(-.54,-.02,phase)*(1.-smoothstep(.12,.95,phase));
	vec3 glow = hue.rgb;
	float light = .24*pow(max(0.,1.-d),2.);
	if (school == 1) {
		// Fire rises in two independently drifting layers over the flat cores.
		vec2 pos = vec2(p.x*5.,p.y*3.+phase*5.);
		float flow = billow(pos)+.48*billow(pos*2.4+vec2(0.,phase*2.));
		float base = 1.-length(vec2(p.x*1.46,(p.y+.06)*.94));
		float flames = smoothstep(.67,1.35,base*flow+base*.6);
		light += flames*smoothstep(-.4,.15,phase)*(1.-smoothstep(.17,.38,p.y));
		glow = mix(vec3(1.,.118,.025),vec3(1.,.88,.26),flames);
	} else if (school == 2) {
		float spoke = pow(.5+.5*cos(angle*12.+phase*2.),14.);
		light += (.26+spoke*.34)*pow(max(0.,1.-abs(d-.47)*8.),2.);
		light += spoke*.4*max(0.,1.-d);
		glow = vec3(1.,.75,.35);
	} else if (school == 3) {
		float arc = .43+.071*sin(angle*6.+phase*5.);
		light += .86*exp(-abs(d-arc)*46.)*billow(p*4.+phase);
		light += pow(.5+.5*sin(7.*angle+9.*d-phase*4.),6.)*.17*max(0.,1.-d);
		glow = vec3(.64,.08,.97);
	} else {
		float shard = pow(.5+.5*sin(7.*angle+turn+phase*2.),20.);
		light += (.16+shard*.35)*max(0.,1.-d);
	}
	float ring = .28+hit*.6;
	light += .32*exp(-abs(d-ring)*55.)*step(0.,phase);
	COLOR = vec4(glow,light*fade*strength*(1.-smoothstep(.78,1.,d)));
}
