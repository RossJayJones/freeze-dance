shader_type spatial;
// The stage and everything on it that isn't a dancer. The same two steps of light and ink as the dancers (toon.gdshader).
// UV.x says what a corner is: 0 its own colour, 1 a share of the stage's colour, 2 a bulb, 3 a loudspeaker's cone, 4 something
// that only shows at night, 5 something that keeps its colour in the ice. UV2.y = 1: it isn't shaded.
render_mode unshaded, shadows_disabled, skip_vertex_transform;
global uniform float ink_px;
global uniform vec3 theme;
global uniform float ice;
global uniform float night;
global uniform float beat;       // the music, in beats
global uniform float thump;      // 1 on the beat, falling away
varying vec3 at;
varying float lit;
varying float kind;

void vertex() {
	vec3 p = VERTEX;
	kind = UV.x;
	if (kind > 2.5 && kind < 3.5) { p.z += 0.035 * thump; }
	if (kind > 3.5 && kind < 4.5) { p *= smoothstep(0.3, 0.9, night); }
	vec3 v = (MODELVIEW_MATRIX * vec4(p, 1.0)).xyz;
	at = mat3(MODEL_MATRIX) * NORMAL;
	lit = 1.0 - UV2.y;
	if (COLOR.a < 0.25) {
		float px = -v.z / (abs(PROJECTION_MATRIX[1][1]) * 540.0);
		vec3 m = mat3(MODELVIEW_MATRIX) * NORMAL;
		m /= length(m) + 1e-6;
		float w = COLOR.r * 0.04 * length(MODEL_MATRIX[1].xyz);
		if (kind > 3.5 && kind < 4.5) { w *= step(0.4, night); }
		v += m * max(w, step(0.001, w) * ink_px * px);
		v.y -= w * 0.35;
		v += normalize(v) * 0.012;
		COLOR.rgb = vec3(0.169, 0.114, 0.086);
		lit = -1.0;
	} else {
		vec3 c = COLOR.rgb;
		float bulb = step(1.5, kind) * step(kind, 2.5);
		// bulbs swell and fade in turn, once in four beats: far too slowly to flash
		c *= mix(1.0, 0.80 + 0.20 * sin(atan(p.y - 1.75, p.x) * 6.0 + p.x * 0.8 - beat * 1.5708), bulb * (1.0 - night));
		c = mix(c, c * theme * 1.9, step(0.5, kind) * step(kind, 1.5));
		float grey = dot(c, vec3(0.30, 0.55, 0.15));
		c = mix(c, mix(vec3(0.34, 0.60, 0.76), vec3(0.90, 0.98, 1.0), clamp(grey * 1.5, 0.0, 1.0)), ice * (kind > 4.5 ? 0.22 : 0.86));
		COLOR.rgb = mix(c, mix(c * vec3(0.36, 0.38, 0.66), vec3(0.10, 0.12, 0.30), 0.62) * mix(1.0, 0.45, bulb), night * (abs(kind - 4.0) < 0.5 ? 0.0 : (kind > 4.5 ? 0.25 : 1.0)));
	}
	VERTEX = v;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec3 c = COLOR.rgb;
	if (lit > 0.001) {
		float d = dot(normalize(at), vec3(-0.36, 0.78, 0.51));
		c *= mix(vec3(1.0), mix(vec3(0.62, 0.56, 0.66), vec3(1.03, 1.02, 0.98), smoothstep(-0.02, 0.05, d)), lit);
	}
	ALBEDO = c;
}
