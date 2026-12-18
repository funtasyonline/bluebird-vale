shader_type canvas_item;
render_mode unshaded;
// Pixel positions in the fountain painting. Only the pool and the three
// cascades move. Leave the stone edges and gold inlays still.
void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE - vec2(656.,640.);
	float side = step(135.,abs(p.x));
	float lip = smoothstep(-380.,-282.,p.y);
	float dx = abs(abs(p.x) - side*(222. + 42.*lip));
	float dy = p.y + side*78.;
	float cascade = (1.-smoothstep(21.,38.,dx)) * smoothstep(-396.,-311.,p.y) * (1.-smoothstep(56.,89.,dy));
	vec4 paint = texture(TEXTURE,UV);
	float wet = smoothstep(.035,.21, paint.b - paint.r) * smoothstep(.0,.21,paint.g - paint.r);
	float t = TIME * 3.6;
	float ripple = sin(p.x*.057 + sin(p.y*.10 - t)) * cos(p.y*.082 + t*.62);
	float flow = sin(p.y*.09 - t*6. + sin(p.x*.32 + t*.5)*3.);
	vec2 warp = mix(vec2(ripple * 3.,sin(p.x*.06 + t)*2.8), vec2(sin(t+p.y*.05),flow*4.6),cascade);
	vec3 pool = texture(TEXTURE,UV+warp*TEXTURE_PIXEL_SIZE).rgb;
	float glint = pow(max(0.,ripple),6.)*.32;
	pool += mix(vec3(.56,.96,1.)*glint,vec3(.21,.16,.12)*(flow*.7+.3),cascade);
	COLOR *= vec4(mix(paint.rgb,pool,wet),paint.a);
}
