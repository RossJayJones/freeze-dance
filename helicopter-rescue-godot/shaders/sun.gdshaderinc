// One sun, high up at the front right. Its colour and its shade's belong to the scene we're in.
global uniform vec3 sun_tint;
global uniform vec3 shade_tint;

vec3 daylight(vec3 n) {
	float d = dot(n, vec3(0.30, 0.78, 0.55)) / (length(n) + 1e-6);
	return mix(shade_tint, sun_tint, smoothstep(0.02, 0.16, d)) + 0.05 * smoothstep(0.80, 0.86, d);
}
