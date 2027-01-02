shader_type spatial;
// The town, the trees and the sky never move, so they work out the sun for themselves, once per corner: a real light makes this
// renderer draw everything it touches a second time. UV.y is glow: a lit window, or the sky at 1 or more.
render_mode unshaded, shadows_disabled;
#include "sun.gdshaderinc"
uniform float shade = 1.0;
uniform vec3 tint = vec3(1.0);

void vertex() {
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float low = mix(0.74, 1.0, smoothstep(-0.2, 3.2, w.y));      // the foot of a wall is darker
	vec3 c = COLOR.rgb;
#ifdef USE_INSTANCING
#endif
	vec3 day = c * daylight(n) * low * shade * tint;
	float g = UV.y;
	c = mix(day, c, min(g, 1.0));
	float far = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	COLOR.rgb = g > 1.5 ? c : mix(c, HAZE, haze(far) * (1.0 - 0.5 * min(g, 1.0)));
}

void fragment() { ALBEDO = COLOR.rgb; }
