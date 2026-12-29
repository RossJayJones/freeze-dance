shader_type spatial;
// Whoever moves: flat colour in two steps of light and the ink outline, in one go.
render_mode unshaded, shadows_disabled, skip_vertex_transform;
#include "bones.gdshaderinc"
#include "sun.gdshaderinc"
uniform vec3 paint[3];           // the bulldozer's own colours, for corners that ask for one in UV.y
uniform float rainbow = 0.0;
varying vec3 at;
varying float lit;

void vertex() {
	vec3 p = VERTEX, n = NORMAL;
	pose(p, n, UV.x);
	if (UV.y > 0.5 && COLOR.a > 0.25) {
		vec3 own = paint[int(UV.y + 0.5) - 1];
		if (rainbow > 0.5 && UV.y < 2.5) {
			own = mix(vec3(0.24, 0.25, 0.30), vec3(0.95, 0.80, 0.80), 0.5 + 0.5 * cos(6.2832 * (VERTEX.x * 0.0098 + VERTEX.y * 0.003 + 0.42 + vec3(0.0, 0.67, 0.36))));
			own *= UV.y > 1.5 ? 0.78 : 1.0;
		}
		COLOR.rgb *= own;
	}
	vec3 v = (MODELVIEW_MATRIX * vec4(p, 1.0)).xyz;
	at = mat3(MODEL_MATRIX) * n;
	lit = COLOR.a > 0.75 ? 1.0 : 0.0;
	if (COLOR.a < 0.25) {
		v = outline(v, mat3(MODELVIEW_MATRIX) * n, COLOR.r, length(MODEL_MATRIX[2].xyz), PROJECTION_MATRIX[1][1]);
		COLOR.rgb = vec3(0.169, 0.114, 0.086);
	}
	VERTEX = v;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() { ALBEDO = COLOR.rgb * mix(vec3(1.0), toon(at), lit); }
