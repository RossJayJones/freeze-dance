// Flattening a wreck: a dent sweeps along from the side that was hit, and the roof folds down.
uniform float crush = 0.0;      // 0 whole, 1 flat; a little over 1 for the squash
uniform vec2 from = vec2(1.0, 0.0);

vec3 squash(vec3 p, out float dented) {
	float along = dot(p.xz, from) / 1.7 * 0.5 + 0.5;
	float k = clamp(crush * 2.0 - along, 0.0, 1.0) + max(crush - 1.0, 0.0);
	dented = clamp(k, 0.0, 1.0);
	float w = sin(p.x * 5.1 + p.z * 3.7) + sin(p.z * 7.3 - p.x * 2.9);
	vec3 q = p;
	q.y = p.y * 0.30 + (p.y > 0.3 ? 0.10 * w + 0.06 : 0.0);
	q.x = p.x * 1.10 + 0.10 * sin(p.z * 6.0 + p.y * 9.0);
	q.z = p.z * 1.24 + 0.10 * sin(p.x * 5.0);
	return mix(p, q, k);
}
