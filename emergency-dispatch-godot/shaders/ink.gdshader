shader_type spatial;
// A thin dark line round the vehicles and the people: the shape again, inside out and a little fatter, pushed back a touch
render_mode unshaded, cull_front, shadows_disabled, skip_vertex_transform;
#include "sun.gdshaderinc"
#include "sway.gdshaderinc"
varying float mist;
global uniform float ink_px;    // thickness, in pixels at 1080 lines
uniform float fine = 1.0;

void vertex() {
	vec3 v = (MODELVIEW_MATRIX * vec4(swayed(VERTEX), 1.0)).xyz;
	vec3 n = normalize(mat3(MODELVIEW_MATRIX) * NORMAL);
	mist = haze(-v.z);
	v += n * ink_px * fine * clamp(26.0 / -v.z, 0.35, 1.0) * -v.z / (abs(PROJECTION_MATRIX[1][1]) * 540.0);
	VERTEX = v + normalize(v) * 0.05;
	NORMAL = n;
}

void fragment() { ALBEDO = mix(vec3(0.085, 0.065, 0.075), HAZE, mist); }
