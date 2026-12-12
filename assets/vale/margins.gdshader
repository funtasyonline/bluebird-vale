shader_type canvas_item;
render_mode unshaded;

// Defocus the painting behind the fixed 4:3 stage, including on tall displays.
void fragment() {
	vec3 wash = vec3(0.0);
	for (int i = 0; i < 12; i++) {
		float angle = float(i) * 2.4;
		vec2 offset = vec2(cos(angle),sin(angle)) * sqrt(float(i)) * .009;
		wash += textureLod(TEXTURE, clamp(UV + offset, vec2(.03), vec2(.97)), 4.).rgb;
	}
	float shade = smoothstep(.12, .78, length(UV - .5));
	COLOR = vec4(mix(wash / 12., vec3(.04, .09, .17), .37 + shade * .52), 1.);
}
