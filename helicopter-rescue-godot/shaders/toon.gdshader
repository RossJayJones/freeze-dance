shader_type spatial;
// The characters: flat colour in two crisp steps of light, and the ink outline, in one go. The outline is the shape again,
// inside out and fatter (COLOR.a = 0, its weight in COLOR.r), nudged down and right so that it runs thin at the top left
// and thick at the bottom right, as in the drawings. There's no Godot light: that would cost the TV a second pass.
render_mode unshaded, shadows_disabled, skip_vertex_transform;
#include "bones.gdshaderinc"
#include "sun.gdshaderinc"
global uniform float ink_px;    // the thinnest an outline may get, in pixels at 1080 lines
uniform float fat = 1.0;
varying vec3 at;
varying float lit;

void vertex() {
	vec3 p = VERTEX, n = NORMAL;
	pose(p, n, UV);
	vec3 v = (MODELVIEW_MATRIX * vec4(p, 1.0)).xyz;
	at = mat3(MODEL_MATRIX) * n;
	lit = 0.0;
	if (COLOR.a < 0.25) {
		float k = length(MODEL_MATRIX[2].xyz);
		float px = -v.z / (abs(PROJECTION_MATRIX[1][1]) * 540.0);
		float w = COLOR.r * 8.0 * k * fat;
		vec3 m = mat3(MODELVIEW_MATRIX) * n;
		m /= length(m) + 1e-6;
		v += m * max(w * 0.58, ink_px * px) + vec3(0.26, -0.38, 0.0) * w;
		v += normalize(v) * k * 0.34;   // back a bit, so that no scraps of it show where two parts meet
		COLOR.rgb = vec3(0.169, 0.114, 0.086);
	} else if (COLOR.a > 0.75) {
		lit = 1.0;
	}
	VERTEX = v;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	ALBEDO = COLOR.rgb * mix(vec3(1.0), daylight(at), lit);
}
