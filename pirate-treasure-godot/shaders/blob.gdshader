shader_type spatial;
// The soft ovals that stand in for shadows on the lowest level. COLOR.a is 1 in the middle and 0 at the edge.
render_mode unshaded, shadows_disabled, blend_mix, depth_draw_never, cull_disabled;
varying vec4 c;

void vertex() {
	c = COLOR;
}

void fragment() {
	ALBEDO = c.rgb;
	ALPHA = c.a;
}
