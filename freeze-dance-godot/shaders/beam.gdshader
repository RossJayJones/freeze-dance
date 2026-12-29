shader_type spatial;
// A soft beam of light, drawn with see-through corners instead of a texture. It only swings and swells slowly.
render_mode unshaded, shadows_disabled, blend_add, depth_draw_never, cull_disabled;
global uniform vec3 theme;
global uniform float ice;
global uniform float night;
uniform float strength = 1.0;
uniform vec3 tint = vec3(1.0, 0.92, 0.75);

void fragment() {
	ALBEDO = mix(tint, theme, 0.25) * COLOR.a * strength * (1.0 - night) * (1.0 - 0.75 * ice);
}
