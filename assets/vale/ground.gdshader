shader_type canvas_item;
uniform sampler2D samples : source_color, filter_linear_mipmap;
uniform int area;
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
		vec3 stone=tex(vec2(0.,0.5),p/vec2(326,190))*vec3(1.06,1.07,1.12);
		if(area==0){
			float d=box(p,vec2(765,561),vec2(428,252));
			col=tex(vec2(0.5),p/vec2(218,139))*vec3(0.79,0.99,1.15);
			if(d>0.) col=stone;
			if(abs(d+5.)<1.5||abs(d+12.)<0.8) col=vec3(0.79,0.64,0.34);
			float rug=box(p,vec2(768,766),vec2(88,63));
			if(rug<0.) col=tex(vec2(0.5),p/vec2(158,102)).grb*vec3(2.6,1.35,0.54)+vec3(0.22,0.08,0.01);
			if(abs(rug+5.)<2.||abs(rug+10.)<0.75) col=vec3(0.89,0.68,0.36);
		}else{col=stone;}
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
