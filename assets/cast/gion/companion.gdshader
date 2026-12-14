shader_type spatial;
render_mode unshaded, cull_back;
// Companion pigments are vertex painted. The last channel selects one of
// eight surface finishes per vertex, allowing one draw surface per pivot.
varying vec3 paint;
varying float finish;
varying vec3 local;
instance uniform float flare = 0.;

void vertex() {
	// glTF stores linear paint. The compatibility renderer shades in sRGB.
	paint = OUTPUT_IS_SRGB ? max(1.055*pow(COLOR.rgb,vec3(.4166667))-.055,vec3(0.)) : COLOR.rgb;
	finish = floor(COLOR.a * 8. + .5);
	local = VERTEX;
}

void fragment() {
	vec3 n=normalize(NORMAL);
	vec3 key=normalize(vec3(-.54,.78,.51));
	vec3 half_light=normalize(key+VIEW);
	float curve = max(0.,dot(half_light,n));
	float diffuse=smoothstep(-.68,.98,dot(n,key));
	float edge=pow(1.-clamp(n.z,0.,1.),2.);
	float soft=pow(curve,11.);
	float sharp=pow(curve,56.);
	float rim=edge*smoothstep(-.26,.74,n.y-.76*n.x);
	vec3 honey=vec3(1.,.83,.55);
	vec3 sky=vec3(.64,.88,1.);
	vec3 bounce=vec3(.57,.48,.53)+vec3(.061,.025,.015)*max(0.,-n.y);
	vec3 color=paint*mix(bounce,vec3(1.12,1.067,1.025),diffuse);
	float grain=fract(54.278*fract(dot(local,vec3(23.13,9.8,61.36))))-.5;
	if (finish < .5) {
		color+=honey*(.056*soft+.19*rim)+grain*.016;
	} else if (finish < 1.5) {
		color+=honey*(.098*soft+.13*sharp+.1*rim);
	} else if (finish < 2.5) {
		// A sky band, a darker horizon and a narrow ground reflection.
		float axis=n.y-.32*n.x;
		color+=paint*(.125*smoothstep(.0,.42,axis)-.27*exp(-pow(abs(axis+.11)*6.,2.)));
		color+=sky*(.138*soft+.27*sharp+.185*rim)+honey*.15*exp(-pow(abs(axis+.42)*11.,2.));
	} else if (finish < 3.5) {
		color+=sky*(.11*soft+.28*sharp+.18*rim);
		color+=paint*(.065+.33*pow(max(0.,dot(n,normalize(vec3(.1,-.82,.65)))),9.));
	} else if (finish < 4.5) {
		color=paint*(1.+.14*diffuse+flare*.42)+.035*soft;
	} else if (finish < 5.5) {
		color=paint*(.92+.12*diffuse)+sky*(.033*rim+.064*sharp);
	} else if (finish < 6.5) {
		color = paint*(.90+.17*diffuse+.32*flare)+honey*.12*soft;
	} else {
		color+=honey*(.046*soft+.12*rim)+grain*.039;
	}
	// Keep separation in silver, water and warm ivory under direct light.
	vec3 glare=max(vec3(0.),color-.82);
	color=min(color,vec3(.82))+.19*(1.-exp(-glare/.19));
	ALBEDO = color * (1.-.145*edge*edge);
}
