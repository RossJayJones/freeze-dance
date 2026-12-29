shader_type spatial;
// The outline: the shape again, inside out, a couple of pixels fatter, and pushed back a touch so it never speckles the paint
render_mode unshaded, cull_front, shadows_disabled, skip_vertex_transform;
#include "crush.gdshaderinc"
global uniform float ink_px; // thickness, in pixels at 1080p
uniform vec3 ink : source_color = vec3(0.105, 0.07, 0.06);

void vertex() {
	vec3 p = VERTEX;
	float dented;
	if (crush > 0.0) { p = squash(p, dented); }
	vec3 v = (MODELVIEW_MATRIX * vec4(p, 1.0)).xyz;
	vec3 n = normalize(mat3(MODELVIEW_MATRIX) * NORMAL);
	v += n * ink_px * -v.z / (abs(PROJECTION_MATRIX[1][1]) * 540.0);
	VERTEX = v + normalize(v) * 0.05;
	NORMAL = n;
}

void fragment() { ALBEDO = ink; }
