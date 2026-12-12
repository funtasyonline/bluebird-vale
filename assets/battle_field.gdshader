shader_type canvas_item;
render_mode unshaded;

uniform sampler2D field : hint_screen_texture, repeat_disable, filter_linear;

void fragment() {
	// Keep the current camera and soften only the scene behind the formation.
	vec2 d = SCREEN_PIXEL_SIZE * 1.35;
	vec3 scene = texture(field, SCREEN_UV).rgb * 0.40;
	scene += texture(field, SCREEN_UV + d).rgb * 0.15;
	scene += texture(field, SCREEN_UV - d).rgb * 0.15;
	scene += texture(field, SCREEN_UV + vec2(d.x, -d.y)).rgb * 0.15;
	scene += texture(field, SCREEN_UV + vec2(-d.x, d.y)).rgb * 0.15;
	float edge = smoothstep(0.24, 0.73, distance(UV, vec2(0.5)));
	// Pool sunlight in the center while keeping the actual terrain visible.
	float sun = 1.0-smoothstep(0.08,0.48,length((UV-vec2(.49,.48))*vec2(.83,1.)));
	scene *= vec3(1.04,1.0,0.98) + vec3(.20,.12,.06)*sun;
	COLOR = vec4(mix(scene, vec3(0.05, 0.09, 0.20), 0.10 + 0.48 * edge), 1.0);
}
