shader_type canvas_item;

// The central 70% of the preview is the glass. The margin holds its bloom.
uniform vec4 tint : source_color;
varying vec4 modulation;

void vertex() {
	modulation = COLOR;
}

float sparkle(vec2 p, float radius) {
	vec2 v = abs(p) / radius;
	float rays = sqrt(v.x) + sqrt(v.y);
	return 1.0 - smoothstep(0.75, 1.1, rays);
}

void fragment() {
	vec2 p = (UV - vec2(0.5)) / 0.35;
	float d = length(p);
	float w = max(fwidth(d) * 0.55, 0.006);
	float lower = smoothstep(-0.9, 0.9, p.y);
	vec3 pearl = vec3(1.0, 0.98, 0.82);
	vec3 edge = mix(tint.rgb, pearl, 0.42);
	vec3 glass = mix(tint.rgb * 0.36, edge, lower);
	glass += 0.22 * smoothstep(0.52, 0.95, d);
	vec4 pet = texture(TEXTURE, UV);
	vec3 color = mix(glass, pet.rgb, pet.a);
	float gleam = 1.0 - smoothstep(0.82 - w, 0.82 + w, length(p + vec2(0.0, 0.15)));
	color = mix(color, edge, 0.45 * (1.0 - gleam) * lower);
	color = mix(color, pearl, 0.19 * (1.0 - smoothstep(0.0, 0.67, length(p + vec2(0.28, 0.63)))));
	// Iridescent rim, a thin ink boundary and two reflected highlights.
	vec3 rim = mix(pearl, edge, smoothstep(-0.65, 0.38, p.x - p.y));
	color = mix(color, rim, smoothstep(0.87 - w, 0.87 + w, d));
	color = mix(color, vec3(0.18, 0.11, 0.22), smoothstep(0.96 - w, 0.99 + w, d));
	vec2 hl = p + vec2(0.43, 0.57);
	float shine = length(vec2(hl.x - hl.y, 2.1 * (hl.y + hl.x)));
	color = mix(color, vec3(1.0), 1.0 - smoothstep(0.2 - w, 0.23 + w, shine));
	color = mix(color, pearl, 1.0 - smoothstep(0.06 - w, 0.08 + w, length(p + vec2(0.14, 0.73))));
	float boundary = smoothstep(1.0 - w, 1.0 + w, d);
	float glow = 0.56 * (1.0 - smoothstep(0.95, 1.38, d));
	vec4 orb = mix(vec4(color, mix(0.88, 1.0, pet.a)), vec4(edge, glow), boundary);
	float pulse = sin(TIME * 3.4);
	float stars = sparkle(p - vec2(0.84, -0.61), 0.29 + 0.09 * pulse)
		+ sparkle(p - vec2(-0.91, 0.64), 0.18 - 0.07 * pulse);
	COLOR = mix(orb, vec4(pearl, 1.0), stars) * modulation;
}
