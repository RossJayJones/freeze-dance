shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
// The street and the grass: painted in their corners' colours, with a fine grain, and the shadows that fall on them
#include "sun.gdshaderinc"
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec2 at;
varying float far;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	at = w.xz;
	far = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	float g = texture(grain, at * 0.23).r - 0.5 + (texture(grain, at * 0.031).r - 0.5) * 0.6;
	vec3 c = COLOR.rgb * (1.0 + g * 0.30 * UV.x);
	float h = haze(far);
	ALBEDO = c * (1.0 - h);
	ROUGHNESS = 1.0;
	EMISSION = mix(c * (SKY_COLOUR + vec3(0.06, 0.035, 0.01)), HAZE, h);
}

void light() { DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * 1.08 * ATTENUATION * LIGHT_COLOR / PI; }
