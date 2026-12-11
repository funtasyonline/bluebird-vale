shader_type canvas_item;

uniform float shift = 0.0;
uniform float stride = 0.0;

void fragment() {
	vec2 uv = UV;
	float lower_body = smoothstep(0.62, 1.0, uv.y);
	float foot = smoothstep(0.35, 0.65, uv.x) * 2.0 - 1.0;
	uv.x += lower_body * stride * 0.018;
	uv.y += lower_body * max(0.0, stride * foot) * 0.035;
	vec4 col = texture(TEXTURE, clamp(uv, vec2(0.0), vec2(1.0)));
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
		col.a = 0.0;
	}
	float peak = max(max(col.r, col.g), col.b);
	float floor_value = min(min(col.r, col.g), col.b);
	float chroma = peak - floor_value;
	if (col.b > col.r * 1.06 && col.b > col.g * 1.06 && chroma > 0.045 && abs(shift) > 0.001) {
		float hue = (4.0 + (col.r - col.g) / chroma) / 6.0 + shift;
		vec3 wheel = clamp(abs(fract(hue + vec3(0.0, 0.66667, 0.33333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
		col.rgb = floor_value + wheel * chroma;
	}
	COLOR = col;
}

