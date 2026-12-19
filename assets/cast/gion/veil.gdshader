shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never;
// Only the animated wisps use this material. Their roots are anchored to the
// wing, jaw, tail or mane. Blue encodes distance along each curved lock.
uniform vec3 tint : source_color = vec3(.478,.55,.718);
varying float tip;
varying vec3 pos;

void vertex() {
	tip = smoothstep(.019,.71,COLOR.b);
	pos=VERTEX;
	float sway=pos.y*7.61+pos.z*3.21+pos.x*6.39-TIME*3.6;
	VERTEX.x += tip*(.057*sin(sway)+.044*cos(sway*.683));
	VERTEX.y += tip*(.06+.037*cos(pos.x*9.+TIME*3.13));
	VERTEX.z += tip*.048*sin(sway*1.11);
}

void fragment() {
	float edge=pow(1.-clamp(normalize(NORMAL).z,0.,1.),1.8);
	vec3 uv=pos*vec3(21.,10.,16.);
	uv.y-=TIME*3.43;
	// Three octaves of folded smoke diminish towards the trailing tips.
	float billow=sin(uv.z+cos(uv.x*.92+sin(uv.y)))+cos(uv.y+cos(uv.x*.83+uv.z));
	float fold=sin(uv.x*1.47+uv.y*.738+uv.z*2.1+3.*billow);
	float ash=.34*fold+.37*billow;
	float fade=smoothstep(.18,1.,tip+.1*ash);
	vec3 core=mix(vec3(.027,.024,.054),vec3(.095,.103,.184),.51+.48*ash);
	float gleam=pow(max(0.,fold),5.);
	vec3 light=tint*(edge*.47+gleam*.33+.054+.194*tip);
	ALBEDO=core+light;
	ALPHA=(1.-fade)*clamp(.551+.14*edge+.154*ash+.1*gleam,.04,.88);
}
