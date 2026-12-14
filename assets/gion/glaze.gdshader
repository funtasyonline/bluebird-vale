shader_type canvas_item;
varying vec2 local;
uniform float patina=0.09;
void vertex(){ local = (MODEL_MATRIX*vec4(VERTEX,0.,1.)).xy; }
float grain(vec2 p){
	vec3 a=fract(vec3(p.xyx)*vec3(.1031,.11369,.13787));
	a+=dot(a,a.yzx+19.19);
	return fract((a.x+a.y)*a.z);
}
float clouds(vec2 p){
	vec2 i=floor(p);
	vec2 q=smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(grain(i),grain(i+vec2(1,0)),q.x),mix(grain(i+vec2(0,1)),grain(i+vec2(1)),q.x),q.y);
}
void fragment(){
	vec2 p=local*vec2(.82,1.4);
	float mottling = clouds(p*.042)+.55*clouds(p*.23)+.37*grain(floor(p))-1.;
	COLOR.rgb*=vec3(.963,.937,.91)+patina*mottling;
}
