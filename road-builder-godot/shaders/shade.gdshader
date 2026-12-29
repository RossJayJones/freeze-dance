shader_type spatial;
// A crisp shadow for whoever turns about: the shape pressed flat onto the ground. The stencil lets each spot darken once.
render_mode unshaded, shadows_disabled, skip_vertex_transform, blend_mix, depth_draw_never, cull_disabled;
stencil_mode read, write, compare_not_equal, 1;
#include "bones.gdshaderinc"
#include "sun.gdshaderinc"
uniform float ground = 0.03;

void vertex() {
	vec3 p = VERTEX, n = NORMAL;
	pose(p, n, UV.x);
	vec3 g = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	float h = max(g.y - ground, 0.0) * 0.8;
	g = vec3(g.x - SUN.x / SUN.y * h, ground, g.z - SUN.z / SUN.y * h);
	VERTEX = (VIEW_MATRIX * vec4(g, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	ALBEDO = vec3(0.13, 0.10, 0.15);
	ALPHA = 0.36;
}
