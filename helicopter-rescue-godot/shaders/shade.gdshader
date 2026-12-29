shader_type spatial;
// A crisp cartoon shadow: the shape pressed flat onto the ground. The stencil lets each spot darken only once.
render_mode unshaded, shadows_disabled, skip_vertex_transform, blend_mix, depth_draw_never, cull_disabled;
stencil_mode read, write, compare_not_equal, 1;
#include "bones.gdshaderinc"
global uniform vec4 fall_tint;
uniform vec3 fall = vec3(0.0, 0.0, -0.1);   // how far it moves in x and z for each metre up

void vertex() {
	vec3 p = VERTEX, n = NORMAL;
	pose(p, n, UV);
	vec3 g = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	g.xz += fall.xz * max(g.y, 0.0);
	g.y = 0.14;
	VERTEX = (VIEW_MATRIX * vec4(g, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	ALBEDO = fall_tint.rgb;
	ALPHA = fall_tint.a;
}
