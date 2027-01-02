shader_type spatial;
// A soft dark patch under a vehicle, on the level that has no real shadows
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;

void fragment() {
	float d = clamp(1.0 - length(UV * 2.0 - 1.0), 0.0, 1.0);
	ALBEDO = vec3(0.10, 0.07, 0.11);
	ALPHA = smoothstep(0.0, 0.45, d) * 0.62;
}
