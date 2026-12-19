shader_type spatial;
render_mode unshaded, cull_back;
// Companion pigments are vertex painted. The last channel selects one of
// seventeen surface finishes per vertex, allowing one draw surface per pivot.
varying vec3 paint;
varying flat float finish;
varying vec3 local;
uniform float flare = 0.;
uniform bool basalt = false;
uniform bool grassland = false;
uniform bool silver_veins = false;
uniform bool moonlight = false;
uniform bool pearl = false;
uniform bool floating = false;

void vertex() {
	// glTF stores linear paint. The compatibility renderer shades in sRGB.
	paint = OUTPUT_IS_SRGB ? max(1.055*pow(COLOR.rgb,vec3(.4166667))-.055,vec3(0.)) : COLOR.rgb;
	finish = floor(COLOR.a * 16. + .5);
	local = VERTEX;
	if (floating && finish < 1.5) {
		// The trailing hem undulates independently of the halo and eyes.
		float hem = 1.-smoothstep(-.62,-.11,local.y);
		float wave = TIME*3.45+local.x*5.54+local.z*3.74;
		VERTEX.y += .038*hem*sin(wave);
		VERTEX.x += .04*hem*sin(TIME*2.43+local.z*3.1);
		VERTEX.z += .072*hem*cos(TIME*3.45+local.x*2.8);
	}
	if (finish > 15.5) {
		float flutter=1.-smoothstep(.17,.93,paint.g);
		VERTEX.x+=flutter*.029*sin(TIME*6.2+local.x*12.+local.y*5.);
		VERTEX.y+=flutter*(.045*sin(TIME*6.+local.x*8.)+.095*flare);
	}
}

// A continuous 3D field keeps the seams fixed to the form. The gap
// between the nearest two cells estimates distance to a fracture.
vec3 cell_seed(vec3 p) {
	vec3 d=fract(p*vec3(.1031,.1030,.0973));
	d+=dot(d,d.yxz+33.33);
	return fract((d.xxy+d.yxx)*d.zyx);
}
vec3 faults(vec3 p) {
	vec3 at=floor(p);
	vec3 uv=fract(p);
	vec3 result=vec3(10.,10.,0.);
	for(int x=-1;x<=1;x++) {
		for(int y=-1;y<=1;y++) {
			for(int z=-1;z<=1;z++) {
				vec3 offset=vec3(float(x),float(y),float(z));
				vec3 seed=cell_seed(offset+at);
				vec3 d=offset+.17+.66*seed-uv;
				float r=dot(d,d);
				if(r<result.x) {
					result=vec3(r,result.x,seed.y);
				} else { result.y=min(r,result.y); }
			}
		}
	}
	return result;
}

void fragment() {
	vec3 n=normalize(NORMAL);
	vec3 key=normalize(vec3(-.54,.78,.51));
	vec3 half_light=normalize(key+VIEW);
	float curve = max(0.,dot(half_light,n));
	float diffuse=smoothstep(-.72,.98,dot(n,key));
	diffuse=mix(diffuse,smoothstep(.29,.52,diffuse),.16);
	float edge=pow(1.-clamp(n.z,0.,1.),2.);
	float soft=pow(curve,11.);
	float sharp=pow(curve,56.);
	float rim=edge*smoothstep(-.26,.74,n.y-.76*n.x);
	vec3 honey=vec3(1.,.83,.55);
	vec3 sky=vec3(.64,.88,1.);
	vec3 bounce=vec3(.54,.50,.606)+vec3(.106,.045,.025)*max(0.,-n.y);
	vec3 color=paint*mix(bounce,vec3(1.12,1.067,1.025),diffuse);
	float grain=fract(54.278*fract(dot(local,vec3(23.13,9.8,61.36))))-.5;
	if (finish > 15.5) {
		color=paint*vec3(1.25,1.07,.94)+vec3(.075,.035,.02)*sin(local.y*11.+TIME*8.);
	} else if (finish < .5) {
		color+=honey*(.056*soft+.19*rim)+grain*.016;
	} else if (finish < 1.5) {
		color+=honey*(.098*soft+.13*sharp+.1*rim);
	} else if (finish < 2.5) {
		// A sky band, a darker horizon and a narrow ground reflection.
		float axis=n.y-.32*n.x;
		color+=paint*(.165*smoothstep(.0,.42,axis)-.31*exp(-pow(abs(axis+.11)*6.,2.)));
		color+=sky*(.138*soft+.27*sharp+.185*rim)+honey*.15*exp(-pow(abs(axis+.42)*11.,2.));
		// Tiny nicks soften the reflected sky on cast metal.
		color+=.05*grain+.113*pow(curve,23.);
		if (grassland) {
			// Satin gold has a dark horizon under its soft studio reflection.
			float belt = smoothstep(-.42,-.22,axis)*(1.-smoothstep(-.22,.16,axis));
			float glint = exp(-pow(abs(axis-.49)*7.,2.));
			color = mix(color,paint*vec3(.94,.91,.83),.52);
			color *= (1.-.33*belt)*(.68+.41*diffuse);
			color += (vec3(1.,.93,.78)*(.17*glint+.57*sharp)+.19*sky*rim)*(.25+.75*paint.r);
			color += honey*.12*exp(-pow(abs(axis+.58)*7.,2.))*paint.r;
		}
	} else if (finish < 3.5) {
		color+=sky*(.11*soft+.28*sharp+.18*rim);
		color+=paint*(.065+.33*pow(max(0.,dot(n,normalize(vec3(.1,-.82,.65)))),9.));
	} else if (finish < 4.5) {
		color=paint*(1.+.14*diffuse+flare*.42)+.035*soft;
	} else if (finish < 5.5) {
		// A curved, cool reflection travels across the enamel eyes as the
		// head turns. Keep the tiny modeled catchlights above it.
		float eye_shine = smoothstep(.34,.59,n.y)*(1.-smoothstep(.6,.82,n.y));
		color=paint*(.92+.12*diffuse)+sky*(.047*rim+.083*sharp);
		color+=vec3(.041,.077,.14)*eye_shine*max(0.,n.z);
		color+=honey*.067*pow(max(0.,dot(n,normalize(vec3(.18,-.73,.85)))),11.);
	} else if (finish < 6.5) {
		color = paint*(.90+.17*diffuse+.32*flare)+honey*.12*soft;
	} else if (finish < 7.5) {
		color+=honey*(.046*soft+.12*rim)+grain*.039;
	} else if (finish==14.) {
		// Fibres are broken into strokes along the grain of a leaf.
		float line=local.x*32.+local.z*26.+sin(local.y*5.+local.z*4.)*.68;
		float groove=abs(fract(line*.42)-.5);
		float stroke=1.-smoothstep(.014,.064,groove);
		float fade=clamp(1.-fwidth(line),0.,1.);
		color*=1.-fade*stroke*(.24+.17*sin(local.y*40.+line));
		color+=honey*(.06*soft+.15*rim)+grain*.025;
	} else if (finish==13.) {
		color+=vec3(.22,.18,.8)*(.16+edge*.8+.13*sin(local.y*15.+local.z*9.-TIME*3.));
	} else {
		bool frost=finish==9.;
		bool molten=finish==12.;
		bool marble=finish==10.;
		bool rock=finish==8.;
		bool dark=finish==11.;
		float freq=molten?5.45:(rock?3.76:(marble?6.73:(frost?7.1:6.1)));
		if (molten && basalt) {freq=3.35;}
		vec3 p=local*freq+vec3(2.3,5.4,11.);
		float aa=length(fwidth(p));
		p+=.11*sin(p.yzx*3.1+cos(p.zxy*1.52))+.038*sin(p.zxy*10.5);
		vec3 cell=faults(p);
		float width=molten?.083:(rock?.037:.031);
		if (molten && basalt) {width=.032;}
		float seam=1.-smoothstep(width*.52,width*1.50+aa*.32,cell.y-cell.x);
		float intensity=clamp(1.04-aa*.79,.04,1.);
		float strength=(molten?1.:clamp(.72+.42*sin(p.y+p.x-2.*p.z),.12,1.));
		float crack=seam*strength*intensity;
		if (molten) {
			float heat=exp(-4.35*(cell.y-cell.x));
			color*=.42+cell.z*.49;
			if(basalt){ color+=vec3(.06,.064,.071)*(.38+diffuse)+sky*soft*.086; }
			color+=vec3(.71,.104,.01)*heat*(basalt?.34:.7)+grain*.03;
			vec3 fire=basalt?vec3(1.05,.16+heat*.13+flare*.37,.014):vec3(1.24,.40+heat*.3+flare*.28,.029);
			color=mix(color,fire,crack);
		} else if (dark) {
			color+=vec3(.18,.17,.31)*soft+sky*.15*sharp+vec3(.023,.022,.047)*diffuse;
			vec3 vein = silver_veins ? vec3(.54,.59,.72) : vec3(.31,.26,.86);
			color+=vein*(crack*(.96+.28*sin(TIME*2.+local.y*4.)+flare)+rim*.65);
		} else if (frost) {
			color*=vec3(.88,1.,1.03)*(.78+.36*cell.z);
			color+=sky*(.15*soft+.33*sharp+.24*edge);
			color=mix(color,vec3(.014,.206,.35),.64*crack);
			color+=sky*.34*(1.-smoothstep(.024,.092,abs(cell.y-cell.x-.103)))*intensity*diffuse;
			color+=vec3(.24,.37,.46)*smoothstep(.66,.77,cell.z)*max(0.,n.y);
		} else if (marble) {
			color=mix(color,vec3(.184,.118,.176),crack*.71);
			color+=grain*.04;
		} else if (rock) {
			color*=vec3(.93,1.02,1.09)*(.82+.26*cell.z);
			color+=honey*(.091*soft+.14*sharp+.089*rim)+grain*.043;
			color=mix(color,vec3(.98,.69,.35),crack*.95);
		} else {
			color*=1.-crack*(grassland?.61:.81);
			if (grassland) color*=(.84+.27*cell.z)+.18*diffuse*smoothstep(.07,.18,cell.y-cell.x);
			color+=grain*.088+honey*.08*soft;
		}
	}
	// Cool reflected sky and a lavender bounce separate the horns and
	// paws from the body without flattening the vertex-painted recesses.
	float sky_edge=smoothstep(.12,.85,n.x+.55*n.y)*edge;
	float fill=1.-smoothstep(.03,.66,n.y);
	color+=(grassland?.66:1.)*vec3(.128,.19,.264)*sky_edge + vec3(.025,.013,.029)*fill*edge;
	if (pearl && (finish<1.5 || finish==3.)) {
		// Pearlescent glaze with an aqua rim opposite a warm reflected key.
		float coast=pow(1.-clamp(n.z,0.,1.),1.19);
		float opal=.5+.5*sin(dot(n,vec3(2.3,8.1,4.1))+local.y*2.8);
		color=mix(color,color*vec3(.83,.94,1.02),coast*.64);
		color+=coast*mix(vec3(.22,.115,.035),vec3(.03,.141,.215),opal);
		color+=sky*(.088*soft+.11*sky_edge)+honey*(.116*sharp+.142*rim);
		color+=paint*vec3(.083,.071,.043)*fill;
	}
	if (moonlight) {
		// A narrow blue key picks out the layers of dark feathers, black
		// fur and the grooves in the steel cuffs against the backlight.
		vec3 glint=vec3(.45,.56,.96);
		if (finish < 3.5 || finish==11.) {
			color+=glint*(.116*soft+.123*sharp+.242*sky_edge+.13*rim);
			color+=vec3(.139,.048,.145)*pow(max(0.,dot(n,normalize(vec3(-.84,-.39,.3)))),4.);
			color*=.881+.128*diffuse;
		}
	}
	// Keep separation in silver, water and warm ivory under direct light.
	vec3 glare=max(vec3(0.),color-.82);
	color=min(color,vec3(.82))+.19*(1.-exp(-glare/.19));
	ALBEDO = color * (1.-.145*edge*edge);
}
