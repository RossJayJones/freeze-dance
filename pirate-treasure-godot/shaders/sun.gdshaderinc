// One sun, high up at the front left, softened like watercolour. Its colour and its shade's belong to the scene we're in.
// paper is the grain of the page that everything is painted on: it stays put while things move over it.
global uniform vec3 sun_tint;
global uniform vec3 shade_tint;
global uniform sampler2D paper : filter_linear_mipmap, repeat_enable;
global uniform float grain;

vec3 daylight(vec3 n, float g) {
	float d = dot(n, vec3(-0.30, 0.80, 0.52)) / (length(n) + 1e-6) + g * 0.35;
	return mix(shade_tint, sun_tint, smoothstep(-0.05, 0.42, d)) + 0.07 * smoothstep(0.80, 0.98, d);
}
