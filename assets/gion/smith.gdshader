shader_type canvas_item;

// Coordinates are in the full orthographic render, including the contact shadow.
const vec2 FIRE = vec2(0.236, 0.698);
const vec2 LAMP = vec2(0.857, 0.683);
const vec2 FLUE = vec2(0.324, 0.114);

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	// Bend the tips inside the opening and leave the stone arch and sill still.
	vec2 p = UV - FIRE;
	float hearth = 1.0 - smoothstep(0.029, 0.054, length(p));
	float flicker = sin(7.0 * TIME) * 0.6 + sin(12.0 * TIME) * 0.4;
	vec2 wave = vec2(sin(8.0 * TIME + p.y * 90.0), sin(11.0 * TIME + p.x * 118.0));
	vec2 sway = wave * vec2(0.0035, 0.006) * hearth * (1.0 - smoothstep(-0.02, 0.02, p.y));
	vec4 paint = texture(TEXTURE, UV + sway);

	float glow = 1.0 - smoothstep(0.01, 0.106, length(p));
	float lamp = 1.0 - smoothstep(0.005, 0.058, distance(UV, LAMP));
	paint.rgb += vec3(1.0, 0.48, 0.075) * (glow * (0.22 + 0.07 * flicker) + lamp * 0.21);

	// A faint curl of smoke. Fade out before reaching the top of the sprite.
	vec2 plume = FLUE - UV;
	if (plume.y > 0.0 && abs(plume.x) < 0.12) {
		float h = plume.y / FLUE.y;
		float drift = 0.048 * h * h + 0.011 * sin(8.0 * h - 2.0 * TIME);
		float width = 0.023 + 0.026 * h + 0.006 * sin(17.0 * h - 3.0 * TIME);
		float smoke = (1.0 - smoothstep(0.0, width, abs(plume.x + drift)));
		smoke *= smoothstep(0.0, 0.09, h) * (1.0 - smoothstep(0.32, 0.98, h)) * 0.24;
		float alpha = mix(paint.a, 1.0, smoke);
		paint.rgb = mix(paint.rgb, vec3(0.90, 0.85, 0.77), smoke / max(0.001, alpha));
		paint.a = alpha;
	}
	COLOR = paint * tint;
}
