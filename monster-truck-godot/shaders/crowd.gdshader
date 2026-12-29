shader_type spatial;
// The crowd: every animal is one instance. Its shirt colour and its rhythm come from INSTANCE_CUSTOM.
render_mode unshaded, shadows_disabled;
#include "fixed.gdshaderinc"
uniform float cheer = 0.0;
varying vec3 shirt;
varying vec3 lit;

void vertex() {
	shirt = INSTANCE_CUSTOM.rgb;
	lit = daylight(normalize(MODEL_NORMAL_MATRIX * NORMAL));
	float ph = INSTANCE_CUSTOM.a * 6.283;
	float hop = max(0.0, sin(TIME * (7.5 + INSTANCE_CUSTOM.a * 2.5) + ph));
	float up = UV.x;               // 1 at the hands
	VERTEX.y += hop * 0.42 * cheer - up * 0.55 * (1.0 - clamp(cheer * 1.6 + 0.25 * step(0.7, INSTANCE_CUSTOM.a), 0.0, 1.0));
	VERTEX.x += sin(TIME * (1.3 + INSTANCE_CUSTOM.a) + ph) * 0.05 * VERTEX.y + up * sin(TIME * 9.0 + ph) * 0.12 * cheer;
}

void fragment() {
	vec3 c = COLOR.a < 0.5 ? shirt : COLOR.rgb;
	ALBEDO = c * lit;
}
