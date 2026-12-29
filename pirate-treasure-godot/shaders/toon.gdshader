shader_type spatial;
// Everything solid: painted colour, soft light, paper grain and an ink outline, in one go. The outline is the shape again,
// inside out and fatter (COLOR.a = 0, its weight in COLOR.r), nudged down and right so that it runs thin at the top left
// and thick at the bottom right, as in the drawings. There's no Godot light: that would cost the TV a second pass.
render_mode unshaded, shadows_disabled, skip_vertex_transform;
#include "life.gdshaderinc"
#include "sun.gdshaderinc"
global uniform float ink_px;    // the thinnest an outline may get, in pixels at 1080 lines
uniform float fat = 1.0;
uniform float near = 0.0;       // drawn as if this much closer to the camera, so that nothing hides it
uniform vec3 blush = vec3(1.0);
varying vec3 facing;
varying float lit;

void vertex() {
	vec3 p = VERTEX, n = NORMAL;
	live(p, n, UV);
	vec3 v = (MODELVIEW_MATRIX * vec4(p, 1.0)).xyz;
	facing = mat3(MODEL_MATRIX) * n;
	lit = 0.0;
	if (COLOR.a < 0.25) {
		float k = length(MODEL_MATRIX[2].xyz);
		float px = -v.z / (abs(PROJECTION_MATRIX[1][1]) * 540.0);
		float left = 1.0 - shift[int(UV.x + 0.5)].w;      // a part that's put away leaves no ink behind
		float w = COLOR.r * 8.0 * k * fat * left;
		vec3 m = mat3(MODELVIEW_MATRIX) * n;
		m /= length(m) + 1e-6;
		v += m * max(w * 0.58, ink_px * px * left) + vec3(0.24, -0.36, 0.0) * w;
		v += normalize(v) * k * 0.34;   // back a bit, so that no scraps of it show where two parts meet
		COLOR.rgb = vec3(0.169, 0.114, 0.086);
	} else if (COLOR.a > 0.75) {
		lit = 1.0;
	}
	v *= 1.0 - near;
	VERTEX = v;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float g = texture(paper, FRAGCOORD.xy * grain).r - 0.5;
	ALBEDO = COLOR.rgb * blush * mix(vec3(1.0), daylight(facing, g), lit) * (1.0 + g * 0.22);
}
