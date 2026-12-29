// A dancer is one mesh. Each corner follows one or two of 32 bones (UV), given as the top three rows of each one's matrix,
// and UV2.x says how much of the second.
uniform vec4 bones[96];

void pose(inout vec3 p, inout vec3 n, vec2 two, float k) {
	int a = int(two.x + 0.5) * 3, b = int(two.y + 0.5) * 3;
	vec4 r0 = mix(bones[a], bones[b], k), r1 = mix(bones[a + 1], bones[b + 1], k), r2 = mix(bones[a + 2], bones[b + 2], k);
	vec4 q = vec4(p, 1.0);
	p = vec3(dot(r0, q), dot(r1, q), dot(r2, q));
	n = vec3(dot(r0.xyz, n), dot(r1.xyz, n), dot(r2.xyz, n));
}
