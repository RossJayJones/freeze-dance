// Everything that moves is one mesh whose parts follow up to 16 bones, given as the top three rows of each one's matrix.
uniform vec4 bones[48];

void pose(inout vec3 p, inout vec3 n, float part) {
	int b = int(part + 0.5) * 3;
	vec4 q = vec4(p, 1.0);
	p = vec3(dot(bones[b], q), dot(bones[b + 1], q), dot(bones[b + 2], q));
	n = vec3(dot(bones[b].xyz, n), dot(bones[b + 1].xyz, n), dot(bones[b + 2].xyz, n));
}
