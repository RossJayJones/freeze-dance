shader_type spatial;
// The shadows of whatever doesn't turn: soft pictures, worked out beforehand (scripts/shadows.gd), lying on the ground.
// Each finds its own on the sheet by INSTANCE_CUSTOM: x, y, width and height.
render_mode unshaded, shadows_disabled, blend_mix, depth_draw_never, cull_disabled;
uniform sampler2D sheet : filter_linear, repeat_disable;

void vertex() { UV = INSTANCE_CUSTOM.xy + UV * INSTANCE_CUSTOM.zw; }

void fragment() {
	ALBEDO = vec3(0.13, 0.10, 0.15);
	ALPHA = texture(sheet, UV).r * COLOR.a;
}
