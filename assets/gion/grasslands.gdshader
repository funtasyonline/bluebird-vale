shader_type canvas_item;
uniform sampler2D terrain : filter_linear_mipmap, repeat_disable;
uniform sampler2D tiles : source_color, filter_linear_mipmap, repeat_enable;
uniform vec2 bounds;
uniform bool north;
varying vec2 position;
void vertex(){position=VERTEX;}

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
vec3 tile(vec2 p,vec2 offset){
	return texture(tiles,offset+.005+.49*abs(fract(p*.5)*2.-1.)).rgb;
}
float crop(vec2 p,vec2 center,vec2 radius,float n){
	float s=length((p-center)/radius);
	return 1.-smoothstep(.65,1.13,s+n*.23);
}
void fragment(){
	vec2 p=position;
	float blade=noise(p*vec2(.27,.18));
	float moss=noise(p*.044);
	float light=noise(p*.0035);
	float drift=noise(p*vec2(.011,.018));
	vec2 rustle=vec2(blade-.5,moss-.5)*9.+vec2(drift-.5,light-.5)*13.;
	vec2 field=(p+rustle)/bounds;
	vec3 weights=texture(terrain,field).rgb;
	vec3 rim=textureLod(terrain,field,3.35).rgb;
	vec3 grass=tile((p+rustle*.24)/vec2(287.,194.),vec2(0));
	grass=mix(grass,vec3(.73,.85,.28),.12+drift*.13);
	grass*=north ? vec3(.71,.95,1.36):vec3(.91,1.,1.06);
	grass*=.74+light*.28+drift*.13+moss*.08+blade*.06;

	// Tall meadow flowers fill the two sunny clearings on the southern plan.
	float gold=0.;
	if(!north){
		gold=max(crop(p,vec2(688.,2726.),vec2(578.,322.),drift),crop(p,vec2(3590.,2450.),vec2(886.,433.),moss));
		grass=mix(grass,grass*vec3(1.12,1.,.75)+vec3(.09,.035,.0),gold);
	}
	p+=vec2(19.*drift,13.*moss);
	vec2 cell=vec2(19.,13.);
	vec2 seed=floor(p/cell);
	float pick=hash(seed);
	if(pick>.95-gold*.50){
		float sway=sin(TIME*1.6+p.y*.046+p.x*.013);
		vec2 bud=mod(p,cell)-cell*.5-vec2(8.*(hash(seed+12.)-.5)+sway,4.*(hash(seed+14.)-.5));
		vec3 tint=pick>.985 && gold<.1 ? vec3(1.,.76,.94) : mix(vec3(1.,.76,.16),vec3(1.,1.,.78),hash(seed+3.));
		grass=mix(grass,grass*.79,1.-smoothstep(.4,2.,length((bud-vec2(0.,2.))*vec2(1.4,.52))));
		grass=mix(grass,tint,1.-smoothstep(.7,2.9,length(bud*vec2(1.,1.3))));
	}
	p=position;

	// Worn sandy lane with broken edges, a flowerless verge and flecks of mica.
	float crust=clamp(rim.r*1.23+weights.r*.34+(blade-.5)*.23+(moss-.5)*.26,0.,1.);
	float path=smoothstep(.28,.97,crust);
	vec3 rock=tile((p+rustle*.35)/vec2(207.,130.),vec2(.5,0));
	vec3 soil=mix(rock,vec3(.87,.677,.427),.84);
	soil*=.69+.15*light+.14*moss+.18*drift+.11*blade;
	float chips=max(0.,blade-.745)*smoothstep(.65,.96,moss);
	soil+=vec3(.4,.39,.32)*chips;
	vec3 col=mix(grass,vec3(.46,.49,.21),smoothstep(.28,.68,crust)*.58);
	col=mix(col,soil,path);
	if(weights.b>.0){
		float bed=cos((p.y+.17*p.x+blade)*.205);
		vec3 earth=vec3(.58,.36,.17)*(.75+bed*.22+blade*.15+drift*.3);
		col=mix(col,earth,smoothstep(.05,.9,weights.b));
	}

	// Wind-driven cloud shade. Each region has its own bank and water depth.
	col*=.94+.076*noise(vec2(p.x*.003+TIME*.027,p.y*.006-TIME*.018));
	if(rim.g>0.){
		float shore=smoothstep(.08,.74,rim.g);
		float foam=1.-smoothstep(.001,.057,abs(rim.g-.50+.035*sin(TIME*2.+p.x*.025)));
		vec2 flow=vec2(p.x*.023+TIME*.21,p.y*.18+TIME*.42);
		float wave=noise(flow+drift*.39);
		vec3 lake=mix(vec3(.49,.9,.76),vec3(.05,.44,.56),rim.g*rim.g*(.69+light*.31));
		lake+=wave*.085+.31*smoothstep(.78,.93,wave)+foam*.3;
		col=mix(col,mix(vec3(.76,.66,.38),lake,smoothstep(.21,.5,rim.g)),shore);
	}
	COLOR=vec4(col,1.);
}
