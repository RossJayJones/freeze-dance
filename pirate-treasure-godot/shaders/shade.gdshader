shader_type spatial;
// A soft-edged brush of shadow: the shape pressed flat onto the ground it stands on. The stencil lets each spot darken once.
render_mode unshaded, shadows_disabled, skip_vertex_transform, blend_mix, depth_draw_never, cull_disabled;
stencil_mode read, write, compare_not_equal, 1;
#include "life.gdshaderinc"
global uniform vec4 fall_tint;
uniform float ground = 0.0;                 // how high the ground is

void vertex() {
	vec3 p = VERTEX, n = NORMAL;
	live(p, n, UV);
	vec3 g = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	float up = max(g.y - ground, 0.0);
	g.xz += vec2(0.42, 0.20) * up;
	g.y = ground + 0.012;
	VERTEX = (VIEW_MATRIX * vec4(g, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	ALBEDO = fall_tint.rgb;
	ALPHA = fall_tint.a;
}
