shader_type spatial;
// The dancers and props: flat colour in two crisp steps of light, an edge of coloured stage light, and the ink outline, in one
// go. The outline is the shape again, inside out and fatter (COLOR.a = 0, its thickness in COLOR.r). There's no Godot light:
// that would cost the TV a second pass.
render_mode unshaded, shadows_disabled, skip_vertex_transform;
#include "bones.gdshaderinc"
global uniform float ink_px;     // the thinnest an outline may get, in pixels at 1080 lines
global uniform vec3 theme;       // the stage's colour
global uniform float ice;        // 0..1 while everyone stands frozen
global uniform float night;
uniform float frost = 0.0;       // this one's own coat of frost
uniform float dim = 0.0;         // out of the spotlight
varying vec3 at;
varying vec3 eye;
varying float lit;

void vertex() {
	vec3 p = VERTEX, n = NORMAL;
	pose(p, n, UV, UV2.x);
	vec3 v = (MODELVIEW_MATRIX * vec4(p, 1.0)).xyz;
	at = mat3(MODEL_MATRIX) * n;
	eye = mat3(INV_VIEW_MATRIX) * -v;
	lit = 1.0 - UV2.y;
	if (COLOR.a < 0.25) {
		float px = -v.z / (abs(PROJECTION_MATRIX[1][1]) * 540.0);
		vec3 m = mat3(MODELVIEW_MATRIX) * n;
		m /= length(m) + 1e-6;
		float w = COLOR.r * 0.04 * length(MODEL_MATRIX[1].xyz);
		v += m * max(w, step(0.001, w) * ink_px * px);
		v.y -= w * 0.35;                 // heavier underneath, as if drawn with a brush
		v += normalize(v) * 0.012;       // back a bit, so that no scraps of it show where two parts meet
		COLOR.rgb = vec3(0.169, 0.114, 0.086);
		lit = -1.0;
	}
	VERTEX = v;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec3 c = COLOR.rgb;
	if (lit > -0.5) {
		vec3 n = normalize(at), e = normalize(eye);
		float d = dot(n, vec3(-0.36, 0.78, 0.51));
		vec3 shadow = mix(vec3(0.66, 0.58, 0.68), theme, 0.22);
		c *= mix(vec3(1.0), mix(shadow, vec3(1.03, 1.02, 0.98), smoothstep(-0.02, 0.05, d)), lit);
		float rim = smoothstep(0.60, 0.68, 1.0 - max(dot(n, e), 0.0)) * smoothstep(0.1, 0.3, n.x + n.y * 0.35 - 0.1);
		c = mix(c, mix(theme, vec3(1.0, 0.95, 0.82), 0.62), rim * 0.62 * lit);
		// frost lies on whatever faces up, and pales the rest
		float snow = smoothstep(0.46, 0.52, n.y + 0.10 * sin(at.x * 9.0 + at.z * 7.0));
		c = mix(c, mix(mix(c, mix(vec3(0.24, 0.42, 0.60), vec3(0.86, 0.96, 1.0), clamp(dot(c, vec3(0.34, 0.50, 0.16)) * 1.15, 0.0, 1.0)), 0.40), vec3(0.93, 0.98, 1.0), snow * 0.85), frost);
	}
	c = mix(c, c * mix(vec3(0.50, 0.48, 0.60), theme, 0.25), dim);
	ALBEDO = mix(c, c * vec3(0.80, 0.82, 1.0), night);
}
