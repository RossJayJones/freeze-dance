shader_type spatial;
render_mode specular_disabled;
// Quicksand: pale wet sand turning slowly round a darker middle, with a few bright glints. Lit and shaded like the ground.
uniform float turn = 0.0;   // how far it has gone round. The game turns it faster when something is stuck in it
uniform float size = 3.3;
varying vec2 p;

void vertex() { p = VERTEX.xz / size; }

void fragment() {
	float r = length(p);
	float a = atan(p.y, p.x);
	float wob = 0.35 * sin(a * 2.0 - r * 5.0 + turn);
	float s = sin(a * 3.0 + 9.0 * sqrt(r) + turn * 3.0 + wob);
	vec3 c = mix(vec3(0.67, 0.53, 0.33), vec3(0.82, 0.69, 0.46), smoothstep(-0.25, 0.05, s));
	c = mix(c, vec3(0.40, 0.28, 0.16), smoothstep(0.30, 0.06, r + 0.03 * s));
	c = mix(c, vec3(0.50, 0.37, 0.22), smoothstep(0.90, 0.97, r + 0.015 * s));
	// the wet shine rides on the crests, brighter towards the light
	float shine = smoothstep(0.90, 0.97, s) * smoothstep(0.2, 0.4, r) * smoothstep(0.92, 0.8, r) * smoothstep(-0.5, 0.6, -p.x - p.y);
	ALBEDO = mix(c, vec3(0.92, 0.88, 0.76), shine * 0.8);
	ROUGHNESS = 1.0;
}
