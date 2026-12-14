shader_type canvas_item;

// Atlas pixel at the prop's origin and signed region width (negative if flipped).
uniform vec3 foot;
uniform float canopy;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	// Only the lowest strip of the prop casts a contact shadow. Sample the
	// silhouette at three blur scales so even a step or table leg meets the soil.
	vec2 p = (UV - 0.5) * vec2(1.4, 0.4);
	vec2 scale = vec2(foot.z, abs(foot.z)) * TEXTURE_PIXEL_SIZE;
	vec2 at = foot.xy * TEXTURE_PIXEL_SIZE + p * scale;
	float level = log2(abs(foot.z) / 400.0);
	float contact = textureLod(TEXTURE, at - vec2(0.002, 0.008) * scale, 1.5 + level).a * 0.43;
	contact += textureLod(TEXTURE, at - vec2(0.010, 0.015) * scale, 3.1 + level).a * 0.27;
	contact += textureLod(TEXTURE, at - vec2(0.026, 0.020) * scale, 4.2 + level).a * 0.16;
	// Fade before samples can cross into the next sprite on the sheet.
	contact *= (1.0 - smoothstep(0.46, 0.52, abs(p.x))) *
		smoothstep(-0.19, -0.06, p.y) * (1.0 - smoothstep(0.025, 0.055, p.y));
	vec2 q = (p - vec2(0.07, -0.035)) / vec2(0.48, 0.15);
	float shade = canopy * (1.0 - smoothstep(0.2, 1.0, dot(q,q)));
	COLOR = vec4(0.12, 0.069, 0.085, contact + shade * (1.0 - contact)) * tint;
}
