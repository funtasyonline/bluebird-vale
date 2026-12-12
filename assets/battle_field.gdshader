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
	COLOR = vec4(mix(scene, vec3(0.08, 0.13, 0.24), 0.13 + 0.26 * edge), 1.0);
}
