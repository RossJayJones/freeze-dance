shader_type spatial;
// An animal: one mesh, whose parts are moved by rig.gd. Three rows of a matrix for each part.
render_mode unshaded, shadows_disabled;
#include "day.gdshaderinc"
uniform vec4 bone[42];
uniform vec3 cap : source_color = vec3(0.85, 0.28, 0.23);
uniform vec3 brim : source_color = vec3(0.56, 0.16, 0.13);
uniform float grey = 0.0;                        // 1: already picked by the other player
varying vec3 lit;

void vertex() {
	int k = int(UV.y + 0.5) * 3;
	vec4 p = vec4(VERTEX, 1.0);
	VERTEX = vec3(dot(bone[k], p), dot(bone[k + 1], p), dot(bone[k + 2], p));
	NORMAL = normalize(vec3(dot(bone[k].xyz, NORMAL), dot(bone[k + 1].xyz, NORMAL), dot(bone[k + 2].xyz, NORMAL)) + vec3(0.0, 0.00001, 0.0));
	vec3 c = COLOR.a > 0.9 ? COLOR.rgb : (COLOR.a > 0.6 ? cap : brim);
	lit = c * daylight(normalize(MODEL_NORMAL_MATRIX * NORMAL), UV.x);
	lit = mix(lit, vec3(dot(lit, vec3(0.3, 0.5, 0.2)) * 0.5 + 0.12), grey);
}

void fragment() { ALBEDO = lit; }
