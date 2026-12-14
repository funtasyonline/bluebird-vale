shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never;

// Only the trailing locks use transparency. Blue increases from root
// to tip along each lock, allowing its base to sit still on the fleece.
varying float tip;
varying vec3 coord;

void vertex() {
	tip = smoothstep(.016,.55,COLOR.b);
	coord = VERTEX;
	float phase = 11. * VERTEX.x + 4. * VERTEX.y + 12. * VERTEX.z + TIME*2.3;
	VERTEX.x += tip*.079*sin(phase);
	VERTEX.y += tip*(.087*cos(phase*.84)+.049*sin(TIME*3.));
}

void fragment() {
	float edge = pow(1.-clamp(normalize(NORMAL).z,0.,1.),1.6);
	float ripple=.5+.5*sin(37.*coord.z+17.*coord.x+5.*TIME+4.*sin(coord.y*9.-TIME));
	float thread=pow(ripple,6.);
	vec3 shadow=mix(vec3(.055,.058,.118),vec3(.156,.106,.314),tip);
	ALBEDO=shadow+vec3(.28,.26,.72)*(edge+.38*thread);
	ALPHA=clamp((1.-tip*.91)*(.56+.35*edge+.18*thread),0.,.94);
}
