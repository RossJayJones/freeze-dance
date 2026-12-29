// The stands and the crowd never move out of the light, so they work out the sun for themselves, once per corner.
// A real light that casts shadows makes this renderer draw everything it touches a second time.
const vec3 SUN = vec3(-0.5434, 0.8233, 0.1647);
const vec3 SUN_COLOUR = vec3(1.0, 0.902, 0.741) * 0.56;
const vec3 SKY_COLOUR = vec3(0.725, 0.765, 0.863) * 0.66;

vec3 daylight(vec3 n) {
	float d = dot(n, SUN);
	return SKY_COLOUR + SUN_COLOUR * mix(clamp(d, 0.0, 1.0), smoothstep(0.0, 0.42, d), 0.6);
}
