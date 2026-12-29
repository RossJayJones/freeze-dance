shader_type canvas_item;
// Smooths jagged edges after the picture is drawn: a third of the price of real multisampling on an old laptop chip
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;

float luma(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec3 m = texture(screen, SCREEN_UV).rgb;
	float a = luma(texture(screen, SCREEN_UV + vec2(-0.5, -0.5) * px).rgb);
	float b = luma(texture(screen, SCREEN_UV + vec2(0.5, -0.5) * px).rgb);
	float c = luma(texture(screen, SCREEN_UV + vec2(-0.5, 0.5) * px).rgb);
	float d = luma(texture(screen, SCREEN_UV + vec2(0.5, 0.5) * px).rgb);
	float lm = luma(m);
	float lo = min(lm, min(min(a, b), min(c, d))), hi = max(lm, max(max(a, b), max(c, d)));
	if (hi - lo > max(0.04, hi * 0.10)) {
		vec2 dir = vec2((c + d) - (a + b), (a + c) - (b + d));
		dir = clamp(dir / (min(abs(dir.x), abs(dir.y)) + max((a + b + c + d) * 0.03, 0.008)), -8.0, 8.0) * px;
		vec3 r1 = 0.5 * (texture(screen, SCREEN_UV + dir * -0.1667).rgb + texture(screen, SCREEN_UV + dir * 0.1667).rgb);
		vec3 r2 = r1 * 0.5 + 0.25 * (texture(screen, SCREEN_UV + dir * -0.5).rgb + texture(screen, SCREEN_UV + dir * 0.5).rgb);
		float l2 = luma(r2);
		m = (l2 < lo || l2 > hi) ? r1 : r2;
	}
	COLOR = vec4(m, 1.0);
}
