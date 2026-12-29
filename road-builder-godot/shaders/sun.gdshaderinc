// One warm lamp, high on the left and a little in front. It never moves, so there are no real lights to pay for.
global uniform float ink_px;    // the thinnest an outline may get, in pixels at 1080 lines
const vec3 SUN = vec3(-0.50, 0.77, 0.40);

// two crisp steps, as in the other games, and a glint on what faces the lamp
vec3 toon(vec3 n) {
	float d = dot(n, SUN) / (length(n) + 1e-6);
	return mix(vec3(0.66, 0.58, 0.66), vec3(1.03, 1.0, 0.94), smoothstep(0.06, 0.20, d)) + 0.06 * smoothstep(0.84, 0.90, d);
}

// soft, for the land
vec3 soft(vec3 n) {
	return vec3(0.60, 0.56, 0.62) + vec3(0.47, 0.45, 0.36) * max(dot(normalize(n), SUN), 0.0) * 1.12;
}

// where a corner of an outline goes: fatter by its weight, a bit down and right as in the drawings, and never thinner than a
// pixel or so. v and n are as the camera sees them, k is the size of a unit.
vec3 outline(vec3 v, vec3 n, float weight, float k, float zoom) {
	float px = -v.z / (abs(zoom) * 540.0);
	float w = weight * 8.0 * k;
	v += n / (length(n) + 1e-6) * max(w * 0.42, ink_px * px) + vec3(0.12, -0.20, 0.0) * w;
	return v + normalize(v) * k * 1.2;     // back a bit, so that no scraps of it show where two parts meet
}
