shader_type spatial;
// The land and the table it stands on. Light and shade are in the corners; one small picture (scripts/land.gd, grain) gives
// the flock, the grit and the wood their grain. COLOR.a says which: 1 grass, tinted by the square; 0.8 earth; 0.6 water;
// 0.4 wood; 0.2 none.
render_mode unshaded, shadows_disabled;
#include "sun.gdshaderinc"
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec4 mask;
varying vec2 at;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = mat3(MODEL_MATRIX) * NORMAL;
	mask = vec4(0.0);
	at = p.xz * 0.55 + vec2(p.y * 0.4, p.y * 0.7);
	if (COLOR.a > 0.9) {
		mask.r = 2.0;
		COLOR.rgb *= INSTANCE_CUSTOM.rgb;
	} else if (COLOR.a > 0.7) {
		mask.g = 2.0;
	} else if (COLOR.a > 0.5) {
		mask.a = 1.0;
		at = p.xz;
	} else if (COLOR.a > 0.3) {
		mask.b = 2.0;
		at = vec2(p.x * 0.07 + 0.5, p.z * 0.45 + p.y * 0.4);
	}
	COLOR.rgb *= soft(n);
}

void fragment() {
	if (mask.a > 0.5) {
		// resin: smooth, with slow bright streaks and a paler edge
		float a = texture(grain, at * vec2(0.30, 0.55) + vec2(TIME * 0.012, TIME * 0.006)).a;
		float b = texture(grain, at * vec2(0.42, 0.75) + vec2(-TIME * 0.010, TIME * 0.009)).a;
		float s = a + b;
		ALBEDO = COLOR.rgb + vec3(0.07, 0.09, 0.09) * smoothstep(1.04, 1.16, s) + vec3(0.30, 0.30, 0.26) * smoothstep(1.40, 1.46, s);
	} else {
		ALBEDO = COLOR.rgb * (mask.r + mask.g + mask.b > 0.0 ? dot(texture(grain, at).rgb, mask.rgb) : 1.0);
	}
}
