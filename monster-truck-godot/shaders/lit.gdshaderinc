// One light, in soft poster steps, with a crisp highlight on shiny things.
const vec3 AMBIENT = vec3(0.725, 0.765, 0.863) * 0.66;
varying vec2 finish; // gloss, glow
varying float steel;

// The Compatibility renderer lights in screen colours, so nothing here is converted to linear.

void light() {
	float d = dot(NORMAL, LIGHT);
	float t = mix(clamp(d, 0.0, 1.0), smoothstep(0.0, 0.42, d), 0.6);
	DIFFUSE_LIGHT += t * ATTENUATION * LIGHT_COLOR / PI;
	float h = clamp(dot(NORMAL, normalize(VIEW + LIGHT)), 0.0, 1.0);
	float s = pow(h, mix(10.0, 140.0, finish.x));
	SPECULAR_LIGHT += smoothstep(0.25, 0.6, s) * finish.x * ATTENUATION * LIGHT_COLOR / PI * 0.28;
}
