shader_type spatial;
// Whatever stands still: as toon.gdshader, without the bones. Many of one kind are drawn at once.
render_mode unshaded, shadows_disabled, skip_vertex_transform;
#include "sun.gdshaderinc"
varying vec3 shine;

void vertex() {
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (COLOR.a < 0.25) {
		v = outline(v, mat3(MODELVIEW_MATRIX) * NORMAL, COLOR.r, length(MODEL_MATRIX[2].xyz), PROJECTION_MATRIX[1][1]);
		COLOR.rgb = vec3(0.169, 0.114, 0.086);
		shine = vec3(0.0);
	} else {
		shine = COLOR.a > 0.75 ? mat3(MODEL_MATRIX) * NORMAL : vec3(0.0);
	}
	VERTEX = v;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() { ALBEDO = COLOR.rgb * (dot(shine, shine) > 0.0 ? toon(shine) : vec3(1.0)); }
