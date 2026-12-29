shader_type spatial;
// An animal's shadow: the same shape pressed flat along the sun's rays. The stencil stops overlapping parts from
// darkening the grass twice.
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled, blend_mix;
stencil_mode read, write, compare_not_equal, 7;
#include "day.gdshaderinc"
uniform vec4 bone[42];
uniform float floor_y = 0.0;
uniform float dark = 0.34;

void vertex() {
	int k = int(UV.y + 0.5) * 3;
	vec4 p = vec4(VERTEX, 1.0);
	p.xyz = vec3(dot(bone[k], p), dot(bone[k + 1], p), dot(bone[k + 2], p));
	vec3 w = (MODEL_MATRIX * vec4(p.xyz, 1.0)).xyz;
	float up = max(w.y - floor_y, 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w.x - SUN.x / SUN.y * up, floor_y + 0.012, w.z - SUN.z / SUN.y * up, 1.0);
}

void fragment() {
	ALBEDO = vec3(0.13, 0.13, 0.24);
	ALPHA = dark;
}
