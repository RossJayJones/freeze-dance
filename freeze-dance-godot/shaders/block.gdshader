shader_type spatial;
// The block of ice round a statue: clear in the middle, bright along its edges
render_mode unshaded, shadows_disabled, blend_mix, depth_draw_never;
uniform float shown = 0.0;
varying vec3 at;

void vertex() { at = VERTEX; }

void fragment() {
	// how near an edge: two of the three sides are close
	vec3 q = abs(vec3(at.x, at.y - 0.5, at.z)) * 2.0;
	float two = max(min(q.x, q.y), max(min(q.y, q.z), min(q.x, q.z)));
	float e = smoothstep(0.80, 0.93, two);
	float d = at.x + at.y * 0.45;
	float gleam = smoothstep(0.045, 0.035, abs(d - 0.10)) + 0.8 * smoothstep(0.018, 0.012, abs(d - 0.19));
	ALBEDO = mix(vec3(0.66, 0.89, 1.0), vec3(1.0), clamp(e * 0.8 + gleam, 0.0, 1.0));
	ALPHA = clamp(0.09 + 0.55 * e + 0.17 * gleam, 0.0, 0.8) * shown * (at.z > 0.0 || FRONT_FACING ? 1.0 : 0.6);
}
