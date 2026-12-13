shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D flow : repeat_enable, filter_linear_mipmap;
varying vec2 p;
void vertex(){
	p = (MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment(){
	vec2 uv = p*vec2(.39,.93);
	float low = texture(flow,p*.09).r;
	float ripple = texture(flow,uv-vec2(.001,.035)*TIME).r;
	float rim = 1.0-smoothstep(.018,.27,COLOR.r);
	vec3 water = mix(vec3(.13,.385,.414),vec3(.275,.69,.637),low*.77+.26*ripple);
	water = mix(water,vec3(.58,.73,.535),rim*.74);
	water += vec3(.43,.55,.5)*smoothstep(.753,.839,ripple);
	water += vec3(.23,.25,.226)*smoothstep(.69,.78,texture(flow,uv*vec2(1.2,2.8)+vec2(.007,.013)*TIME).r);
	float bridge = 1.-smoothstep(.21,1.67,abs(p.y+.06));
	water *= mix(vec3(1.),vec3(.54,.61,.68),bridge);
	ALBEDO = water + vec3(.35,.35,.29)*smoothstep(.878,.973,rim);
}
