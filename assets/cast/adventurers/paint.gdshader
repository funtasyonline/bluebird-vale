shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 hair : source_color = vec4(0.);
uniform vec4 cloth : source_color = vec4(0.);
uniform vec4 skin : source_color = vec4(0.);

void fragment() {
	vec3 base = texture(art,UV).rgb;
	float warm = smoothstep(.06,.22,base.r-base.b)*smoothstep(.15,.43,base.r)*smoothstep(.05,.22,base.g);
	float tone = dot(base,vec3(.30,.56,.14));
	vec3 peach = OUTPUT_IS_SRGB ? vec3(.98,.81,.67) : vec3(.956,.621,.408);
	base = mix(base,base*skin.rgb/peach,warm*skin.a);
	base = mix(base,(.04+tone*1.75)*hair.rgb,hair.a*(1.-warm)*.78);
	base = mix(base,base*cloth.rgb*1.8,cloth.a*(1.-warm)*.50);
	float key = max(dot(NORMAL,normalize(vec3(-.45,.65,.72))),0.);
	float rim = pow(1.-max(dot(NORMAL,VIEW),0.),3.0);
	// Preserve the painted gradients and lift dark hair against the silhouette.
	float sheen = pow(max(0.,dot(NORMAL,normalize(vec3(.37,.52,.78)))),10.);
	vec3 lit = base*vec3(1.03,1.,.98)*(.85+.27*key)+vec3(.12,.10,.09)*rim*key;
	lit += vec3(.067,.05,.046)*sheen*(1.-tone);
	ALBEDO = lit;
}
