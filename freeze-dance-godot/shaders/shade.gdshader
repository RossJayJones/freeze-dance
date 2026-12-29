shader_type spatial;
// A crisp cartoon shadow: the shape pressed flat onto the floor. The stencil lets each spot darken only once.
render_mode unshaded, shadows_disabled, skip_vertex_transform, blend_mix, depth_draw_never, cull_disabled;
stencil_mode read, write, compare_not_equal, 1;
#include "bones.gdshaderinc"
global uniform float ice;

void vertex() {
	vec3 p = VERTEX, n = NORMAL;
	pose(p, n, UV, UV2.x);
	vec3 g = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	g.xz += vec2(0.30, -0.42) * max(g.y, 0.0);
	g.y = 0.006;
	VERTEX = (VIEW_MATRIX * vec4(g, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	ALBEDO = mix(vec3(0.07, 0.04, 0.10), vec3(0.10, 0.28, 0.42), ice);
	ALPHA = 0.42;
}
