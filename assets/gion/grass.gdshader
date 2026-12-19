shader_type canvas_item;
uniform sampler2D routes : filter_linear, repeat_disable;
uniform sampler2D wilds : filter_linear, repeat_disable;
uniform sampler2D tiles : source_color, filter_linear_mipmap;
uniform float unit;
uniform vec4 field;
varying vec2 world;
void vertex(){world=VERTEX;}
float hash(vec2 p){
	vec3 a=fract(vec3(p.xyx)*vec3(.1031,.11369,.13787));
	a+=dot(a,a.yzx+19.19);
	return fract((a.x+a.y)*a.z);
}
float noise(vec2 v){
	vec2 p=floor(v),f=fract(v);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(p),hash(p+vec2(1,0)),f.x),mix(hash(p+vec2(0,1)),hash(p+vec2(1)),f.x),f.y);
}
vec3 sample_tile(vec2 v,vec2 offset){
	return texture(tiles,offset+.005+.49*abs(fract(v*.5)*2.-1.)).rgb;
}
void fragment(){
	vec2 p=world;
	vec2 uv=p/unit;
	float patch=noise(p*.012);
	float grass=noise(p*.042);
	float grain=noise(p*.19);
	vec2 d=vec2(patch-.5,grass-.5)*11.+vec2(grain-.5)*8.;
	float rural=smoothstep(140.,177.,max(abs(uv.x-240.),abs(uv.y-240.)));
	vec2 drift=vec2(noise(p*.006),noise(p*.006+31.))-.5;
	vec2 line=(p+d*(1.+1.45*rural)+drift*(5.+35.*rural))/(480.*unit);
	vec2 road=texture(routes,line).rg;
	vec3 leaf=sample_tile((p+d*.3)/vec2(308.,190.),vec2(0));
	// Stagger the second paving sample at reflected tile seams.
	vec2 lane=(p+d*.25+drift*14.)/vec2(212.,152.);
	vec3 stone=sample_tile(lane,vec2(.5,0.));
	vec2 fold=smoothstep(vec2(.62),vec2(1.),abs(fract(lane)*2.-1.));
	stone=mix(stone,sample_tile(lane+.51,vec2(.5,0.)),max(fold.x,fold.y)*.82);
	vec3 green=leaf*vec3(.57,.965,1.48);
	float sun=noise(p*.0033);
	green=mix(green,vec3(.26,.72,.54),.32+.12*sun);
	green*=.78+sun*.20+grass*.105+patch*.10+grain*.095;
	float value=dot(stone,vec3(.34,.52,.14));
	vec3 cobble=mix(stone,vec3(value)*vec3(.98,1.04,1.11),.80);
	vec3 path=mix(cobble,vec3(.86,.873,.90)*(.88+.14*patch+.07*grain),.24);
	path=mix(path,vec3(.73,.62,.55)*(.76+.24*patch+.18*grain),rural*.68);
	road.r*=1.-rural*.55*grass;
	vec3 col=mix(green,mix(path*.82,green,.22),smoothstep(0.,.45,road.r));
	col=mix(col,path,smoothstep(.42,.95,road.r));
	float flowers=texture(wilds,uv/vec2(textureSize(wilds,0))).a;
	col=mix(col,col*vec3(1.15,.99,.70)+vec3(.035,.035,0.),flowers*(.57+.35*patch));
	if(flowers>.0 && hash(floor(p/vec2(19.,11.)))>.74){
		float bud=length(mod(p,vec2(19.,11.))-vec2(9.,5.)-d*.54);
		col=mix(col,vec3(1.,.82,.21),flowers*(1.-smoothstep(1.,3.1,bud)));
	}
	// Blend the ends of the furrows into the turf. Leave the farm aisle clear.
	vec2 edge=min(uv-field.xy,field.xy+field.zw-uv);
	if(min(edge.x,edge.y)>-1.){
		float row=sin((uv.y-1.+.24*grass)*1.5708);
		float soil=smoothstep(-.6,1.,min(edge.x,edge.y)+patch+.65*grass-.85);
		vec3 earth=vec3(.51,.31,.16)*(.75+row*.16+grain*.18+patch*.17+grass*.10);
		col=mix(col,earth,soil*(1.-smoothstep(.0,.58,road.r)));
	}
	if(road.g>.0){
		vec2 flow=p*vec2(.024,.163);
		float wave=noise(flow+vec2(TIME*.35,TIME*.55)+patch*.3);
		float depth=smoothstep(.0,.95,road.g);
		vec3 lake=mix(vec3(.45,.85,.72),vec3(.045,.31,.44),depth*(.67+.33*sun));
		lake+=.1*wave+.30*smoothstep(.77,.94,wave);
		col=mix(col,lake,smoothstep(.0,.26,road.g));
	}
	COLOR=vec4(col,1.);
}
