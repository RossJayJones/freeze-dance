shader_type spatial;
// Soft glows, drawn with see-through corners instead of a texture. UV.y: when a bulb twinkles.
render_mode unshaded, shadows_disabled, blend_mix, depth_draw_never, cull_disabled;
uniform float strength = 0.6;

void vertex() {
	COLOR.a *= strength;
	if (UV.y > 0.0) {
		COLOR.a *= 0.15 + 0.85 * (0.5 + 0.5 * sin(TIME * (2.2 + UV.y) + UV.y * 40.0));
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a;
}
