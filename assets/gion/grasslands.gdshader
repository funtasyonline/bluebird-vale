shader_type canvas_item;
uniform sampler2D terrain : filter_linear_mipmap, repeat_disable;
uniform sampler2D tiles : source_color, filter_linear_mipmap, repeat_enable;
uniform vec2 bounds;
uniform bool north;
uniform bool valley;
uniform bool west;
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
// Uneven courses of rounded fieldstone. Adjacent courses are offset to
// break up the joints. The same stone keeps its tint as the camera moves.
vec3 cobble(vec2 p, vec3 sand, vec3 paving, float grain) {
	vec2 uv=p/vec2(20.,13.);
	uv.x+=.53*floor(uv.y);
	vec2 cell=floor(uv);
	vec2 center=fract(uv)-.5;
	float seed=hash(cell);
	center.x+=.09*(seed-.5);
	float rim=length(max(abs(center)-vec2(.24,.21),0.));
	float shade=.95+seed*.14-center.y*.13+(grain-.5)*.10;
	float inset=smoothstep(.14,.245,rim);
	vec3 face=paving*shade;
	face=mix(face,sand*.73,inset*.73);
	face+=vec3(.095,.078,.045)*inset*(1.-smoothstep(-.42,-.19,center.y));
	return mix(face,sand,smoothstep(.219,.286,rim));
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
	// Cool southern palms, a warmer northern meadow and mint by the western pools.
	vec3 foliage = north ? vec3(.32,.68,.34) : vec3(.22,.68,.49);
	grass*=north ? vec3(.68,.95,1.32) : vec3(.55,.92,1.55);
	grass=mix(grass,foliage,.31+drift*.11);
	if(valley) grass*=vec3(.74,.79,.85);
	grass*=.74+light*.28+drift*.13+moss*.08+blade*.06;
	vec2 tuft=vec2(p.x+2.*sin(p.y*.38),p.y+2.*drift);
	float stalk=noise(tuft*vec2(.52,.15));
	grass+=vec3(.058,.068,.024)*smoothstep(.62,.91,stalk)*smoothstep(.37,.7,drift);

	// Tall meadow flowers fill the two sunny clearings on the southern plan.
	float gold=0.;
	if(west){
		gold=max(crop(p,vec2(1980.,1270.),vec2(784.,453.),drift),crop(p,vec2(1340.,3150.),vec2(814.,385.),moss));
		gold=max(gold,crop(p,vec2(3510.,3120.),vec2(655.,347.),drift));
		grass=mix(grass,grass*vec3(1.20,1.05,.86)+vec3(.10,.076,.007),gold);
	}else if(!north&&!valley){
		gold=max(crop(p,vec2(688.,2726.),vec2(578.,322.),drift),crop(p,vec2(3590.,2450.),vec2(886.,433.),moss));
		grass=mix(grass,grass*vec3(1.12,1.,.75)+vec3(.09,.035,.0),gold);
	}
	p+=vec2(19.*drift,13.*moss);
	vec2 cell=vec2(19.,13.);
	vec2 seed=floor(p/cell);
	float pick=hash(seed);
	if(pick>(valley?.982:.95)-gold*.50){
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
	if(valley){
		soil=mix(soil,rock*vec3(1.12,1.01,.92),.43);
		soil*=.95+blade*.15;
	}else if(path>.03){
		vec3 stone=north ? vec3(.88,.74,.53) : vec3(.75,.737,.715);
		if(!north) soil=mix(soil,vec3(.64,.588,.55)*(.85+.30*blade),.55+.22*light);
		stone*=.8+.22*light+.10*drift;
		vec3 pave=cobble(p+rustle*.56+vec2(21.*light,13.*drift),soil,stone,blade);
		soil=mix(soil,pave,smoothstep(.38,.93,crust)*(.41+.58*moss));
		soil=mix(soil,rock, .25+.07*light);
	}
	vec3 col=mix(grass,vec3(.39,.44,.23),smoothstep(.12,.68,crust)*.58);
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
		vec3 lake=mix(vec3(.38,.75,.67),vec3(.03,.36,.42),rim.g*rim.g*(.69+light*.31));
		lake+=wave*.085+.31*smoothstep(.78,.93,wave)+foam*.3;
		col=mix(col,mix(vec3(.76,.66,.38),lake,smoothstep(.21,.5,rim.g)),shore);
	}
	COLOR=vec4(col,1.);
}
