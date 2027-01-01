shader_type spatial;
// Falling snow: one mesh of small solid flakes, each finding its own way down. UV and UV2.x are where a flake
// starts, UV2.y its phase, from which comes its speed too.
render_mode unshaded, shadows_disabled, cull_disabled;
global uniform vec4 wash;
uniform vec2 spread = vec2(1.0);        // for a screen wider or taller than a TV

void vertex() {
	vec3 at = vec3(UV.x * spread.x, UV2.x * spread.y, UV.y);
	at.y = mod(at.y - TIME * (1.2 + 0.7 * fract(UV2.y * 7.3)), 22.0 * spread.y) - 2.0;
	at.x += sin(TIME * 0.9 + UV2.y) * 0.45;
	float d = at.x - wash.x;
	at.x += sign(d) * wash.y * 1.6 * exp(-d * d * 0.10) * smoothstep(9.0, 0.0, at.y);
	VERTEX += at;
}

void fragment() { ALBEDO = vec3(0.985, 0.992, 1.0); }
