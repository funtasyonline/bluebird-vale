shader_type canvas_item;

// Use the actors' warm silhouette color. Keep the stroke thinner on distant
// foliage and preserve the parent node's fade when Rowan walks behind a prop.
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 pixel = fwidth(UV);
	vec2 d = min(pixel * 0.88, TEXTURE_PIXEL_SIZE * 2.0);
	vec4 p = texture(TEXTURE, UV, -0.35);
	vec4 neighbors = texture(TEXTURE, UV + d) + texture(TEXTURE, UV - d)
		+ texture(TEXTURE, UV + vec2(d.x, -d.y)) + texture(TEXTURE, UV - vec2(d.x, -d.y));
	float strength = 1.0 - smoothstep(2.5, 7.5, pixel.x / TEXTURE_PIXEL_SIZE.x);
	float rim = min(0.74, neighbors.a * 0.36) * strength;
	// Bring back the contrast of small bevels, window bars and individual leaves.
	vec3 detail = (p.rgb - neighbors.rgb * 0.25) * strength;
	vec3 paint = (p.rgb - 0.5) * 1.09 + 0.475 + detail * 0.62;
	vec3 stroke = vec3(0.105, 0.052, 0.083);
	COLOR = vec4(mix(stroke, paint, p.a), p.a + (1.0 - p.a) * rim) * tint;
}
