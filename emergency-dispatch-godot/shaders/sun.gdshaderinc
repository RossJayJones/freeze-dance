// The late sun, the sky's own light and the haze, the same for everything. stage.gd sets its DirectionalLight3D to match.
// The Compatibility renderer lights in screen colours, so nothing here is converted to linear.
const vec3 SUN = vec3(-0.420, 0.720, 0.552);
const vec3 SUN_COLOUR = vec3(1.0, 0.80, 0.55) * 0.66;
const vec3 SKY_COLOUR = vec3(0.60, 0.66, 0.86) * 0.66;
const vec3 HAZE = vec3(0.93, 0.70, 0.52);

vec3 daylight(vec3 n) {
	float d = dot(n, SUN);
	// what's turned away from the sky gets a little warm light back from the street
	return SKY_COLOUR * (0.86 + 0.14 * n.y) + vec3(0.06, 0.035, 0.01) + SUN_COLOUR * mix(clamp(d, 0.0, 1.0), smoothstep(0.0, 0.42, d), 0.6);
}

float haze(float far) { return smoothstep(38.0, 150.0, far) * 0.80; }
