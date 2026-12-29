shader_type spatial;
// The road. Each square's piece has up to four arms, and INSTANCE_CUSTOM holds when each was laid: 0 long ago, positive from
// the middle outwards, negative from the edge inwards. Earth is pressed flat first, then the tarmac comes up out of it
// behind the bulldozer, then the kerbstones and the dashes hop into place one by one.
// UV: which arm, and how far from the middle (0 to 0.5). UV2: what it is (0 earth, 1 tarmac, 2 kerb, 3 paint), and rainbow.
render_mode unshaded, shadows_disabled;
#include "sun.gdshaderinc"
global uniform float rb_now;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec2 at;
varying float grit;

vec3 hue(float h) {
	// the rainbow's own six colours, a little muted
	vec3 c = 0.5 + 0.5 * cos(6.2832 * (h + vec3(0.0, 0.67, 0.36)));
	return mix(vec3(0.26, 0.27, 0.33), vec3(0.93, 0.80, 0.80), c);
}

void vertex() {
	float born = INSTANCE_CUSTOM[int(UV.x + 0.5)];
	float up = 1.0;
	if (abs(born) > 0.001) {
		float far = born > 0.0 ? UV.y : 0.5 - UV.y;
		float wait = UV2.x < 0.5 ? -0.02 : (UV2.x < 1.5 ? 0.10 : (UV2.x < 2.5 ? 0.24 : 0.36));
		float t = (rb_now - abs(born) - wait - far * 0.48) / (UV2.x < 1.5 ? 0.10 : 0.20);
		t = clamp(t, 0.0, 1.0);
		up = t;
		if (UV2.x > 1.5) {
			float k = t - 1.0;       // overshoots
			up = 1.0 + 3.2 * k * k * k + 2.2 * k * k;
		}
	}
	VERTEX.y += (up - 1.0) * (UV2.x > 1.5 ? 0.16 : 0.09);
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (UV2.y > 0.5) {
		COLOR.rgb = hue(p.x * 0.19 + p.z * 0.12);
	}
	COLOR.rgb *= soft(mat3(MODEL_MATRIX) * NORMAL);
	at = p.xz * 0.9;
	grit = UV2.x > 1.5 ? 0.0 : 2.0;
}

void fragment() { ALBEDO = COLOR.rgb * mix(1.0, texture(grain, at).g, grit * 0.5) * (1.0 + grit * 0.5); }
