shader_type canvas_item;
render_mode unshaded;
// Coordinates are in the original painted atlas, relative to the basin center.
// Flow is confined to water so the bird, gold filigree and masonry stay still.
void fragment() {
	vec2 pixel = UV / TEXTURE_PIXEL_SIZE;
	vec2 p = pixel - vec2(1347., 520.);
	float lip = smoothstep(-228., -198., p.y);
	float outside = smoothstep(129., 154., abs(p.x));
	float dx = abs(abs(p.x) - outside*(143. + 16.*lip));
	float dy = p.y + outside*46.;
	float cascade = (1.-smoothstep(11.,18.,dx)) * smoothstep(-224., -190., p.y) * (1.-smoothstep(35.,61.,dy));
	vec4 paint = texture(TEXTURE,UV);
	float wet = smoothstep(.035,.21, paint.b - paint.r) * smoothstep(.0,.21,paint.g - paint.r);
	float t = TIME * 3.6;
	float ripple = sin(p.x*.091 + sin(p.y*.16 - t)) * cos(p.y*.13 + t*.62);
	float flow = sin(p.y*.145 - t*6. + sin(p.x*.52 + t*.5)*3.);
	vec2 warp = mix(vec2(ripple * 2.,sin(p.x*.095 + t)*1.8), vec2(sin(t+p.y*.08),flow*3.),cascade);
	vec3 pool = texture(TEXTURE,UV+warp*TEXTURE_PIXEL_SIZE).rgb;
	float glint = pow(max(0.,ripple),6.)*.32;
	pool += mix(vec3(.56,.96,1.)*glint,vec3(.21,.16,.12)*(flow*.7+.3),cascade);
	COLOR *= vec4(mix(paint.rgb,pool,wet),paint.a);
}
