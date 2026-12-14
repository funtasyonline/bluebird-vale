shader_type canvas_item;
uniform sampler2D samples : source_color, filter_linear_mipmap;
uniform sampler2D masonry : source_color, filter_linear_mipmap;
uniform int area;
uniform vec2 custom_bounds = vec2(0.0);
uniform float inset = 0.0;
uniform vec4 rug_tint : source_color = vec4(0.0);
uniform vec2 lanterns[6];
uniform int lamp_count;
varying vec2 at;
void vertex(){at=VERTEX;}
float sq(vec2 v){return dot(v,v);}
float hash(vec2 v){return fract(sin(dot(v,vec2(39.49,87.31)))*14831.1);}
float noise(vec2 v){
	vec2 p=floor(v),f=fract(v);f=f*f*(3.0-2.0*f);
	return mix(mix(hash(p),hash(p+vec2(1,0)),f.x),mix(hash(p+vec2(0,1)),hash(p+vec2(1)),f.x),f.y);
}
vec3 tex(vec2 off,vec2 p){
	vec2 mirror=abs(fract(p*0.5)*2.0-1.0);
	return texture(samples, off+0.005+mirror*0.49).rgb;
}
float box(vec2 p,vec2 center,vec2 h){
	vec2 d=abs(p-center)-h;
	return length(max(d,vec2(0)))+min(max(d.x,d.y),0.0);
}
void fragment(){
	vec2 p=at;
	float light=0.92+noise(p*0.008)*0.14;
	vec3 col;
	if(area<2){
		bool hall = area == 0;
		// Mirror the interior of the material swatches to avoid bleeding the wall
		// tiles into the floor at mip boundaries. Foreshorten along the depth axis.
		vec2 scale = hall ? vec2(186., 116.) : vec2(249., 156.);
		vec2 ground = p;
		if (!hall) {
			ground += vec2(noise(p*.011),noise(p*.014+80.)) * 15.;
			ground.x += .37*p.y;
		}
		vec2 tile = abs(fract(ground / (2. * scale))*2. - 1.);
		vec2 offset = hall ? vec2(0.) : vec2(0.5, 0.);
		col = texture(masonry, offset + 0.006 + tile*0.488).rgb;
		if (!hall) {
			// Offset an additional patch near mirrored joins to break up repetition.
			vec2 seam = smoothstep(vec2(.62),vec2(1.),abs(tile*2.-1.));
			vec2 alt = abs(fract(ground/(2.*scale)+.25)*2.-1.);
			col = mix(col,texture(masonry,offset+.006+alt*.488).rgb,max(seam.x,seam.y)*.78);
		}
		float wash = noise(p*0.004);
		if (hall) {
			col = mix(col, vec3(.91,.76,.52),.32) * vec3(.95,1.,1.05);
			// Bands of warm light under the clerestory windows.
			float panes = smoothstep(.30,.52,abs(fract((p.x - p.y*.46)/138.)-.5));
			light *= .91 + .10*wash + .095*panes*(1.-smoothstep(280.,730.,p.y));
			bool room = rug_tint.a>0.;
			vec2 local = (p-vec2(768.,523.))/vec2(174.,107.);
			float rug = room ? (abs(local.x)+abs(local.y)-1.)*85. : box(p,vec2(768.,640.),vec2(100.,150.));
			if(custom_bounds.x == 0. && rug < 0.) {
				vec3 weave = tex(vec2(.5),p/vec2(146.,90.));
				col = (room ? rug_tint.rgb : vec3(.17,.34,.56)) * (.82 + .4*weave.g + .18*noise(p*.26));
				if (room && abs(rug+18.) < 2. && sin((local.x-local.y)*34.) > .15) col = vec3(.85,.57,.28);
				if(abs(rug+4.)<1.7 || abs(rug+10.)<.8) col=vec3(.95,.73,.37);
			}
		} else {
			col = mix(col,vec3(.31,.30,.39),.24);
			light *= .68 + .43*wash;
		}
		for (int i=0;i<lamp_count;i++) {
			vec2 delta = (p-lanterns[i]) / vec2(162.,104.);
			float glow = max(0.,1.-length(delta));
			glow *= glow * (1. + .035*sin(TIME*4.+float(i)));
			col += vec3(.64,.34,.11)*glow*(hall ? .34 : 1.);
		}
	}else if(custom_bounds.x > 0.) {
		// A grass border marks the edge of the playable field.
		vec2 half_size=custom_bounds*.5;
		float edge=box(p,half_size,half_size-vec2(inset));
		float speckle=noise(p*.048)-.5;
		col=tex(vec2(0.),p/vec2(383,264))*vec3(.86,.96,.97);
		col*=mix(vec3(1.),vec3(.43,.59,.56),smoothstep(-6.,18.,edge+speckle*14.));
	}else{
		float patch=noise(p*0.027);
		float grit=noise(p*0.146);
		float rough=(patch-0.5)*18.+(grit-0.5)*13.;
		float road=box(p,vec2(1230.,864.+9.*sin(p.x*0.012)),vec2(1250.,82.));
		road=min(road,box(p,vec2(603,789),vec2(86,72)));
		road=min(road,box(p,vec2(1344,894),vec2(73,535)));
		road=min(road,box(p,vec2(848,738),vec2(42,334)));
		road=min(road,box(p,vec2(1956,933),vec2(50,531)));
		road=min(road,box(p,vec2(1434,534),vec2(551,46)));
		road=min(road,box(p,vec2(1453,1415),vec2(538,51)));
		road=min(road,box(p,vec2(1300,866),vec2(167,136)));
		float trail=box(p,vec2(2812,866.+14.*sin(p.x*0.019)),vec2(285,58));
		vec3 grass=tex(vec2(0.),p/vec2(383,264))*vec3(0.86,0.96,0.97);
		vec3 rock=tex(vec2(0.5,0.),p/vec2(341,226))*vec3(1.03,1.02,1.06);
		col=mix(grass,rock,1.-smoothstep(-9.,5.,road+rough));
		col=mix(col,mix(rock,vec3(0.72,0.53,0.32)*(.85+patch*.3),.75),1.-smoothstep(-25.,9.,trail+rough));
		float meadow=box(p,vec2(3424,902),vec2(400,350));
		col*=mix(vec3(.85,.97,.94),vec3(1.),smoothstep(-3.,9.,meadow+rough));
		float river=abs(p.x-2568.)-132.+rough*0.33;
		float pond=(length((p-vec2(1675.,1234.))/vec2(185.,94.))-1.)*95.+rough*0.36;
		float water=min(pond,river);
		if(water<12.){
			vec3 lake=mix(vec3(.12,.42,.46),vec3(.34,.71,.70),smoothstep(-84.,2.,water));
			float ripple=noise(p*vec2(.034,.23)+vec2(TIME*.3,TIME*.6));
			lake+=smoothstep(.72,.92,ripple)*.21+.05*ripple;
			col=mix(lake,mix(rock*.82,col,smoothstep(6.,12.,water)),smoothstep(-2.,2.,water));
		}
	}
	COLOR=vec4(col*light,1.);
}
