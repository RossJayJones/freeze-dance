shader_type spatial;
// Everything solid that isn't an animal or the ground. In a MultiMesh, each copy's colour tints it.
render_mode unshaded, shadows_disabled;
#include "day.gdshaderinc"
uniform vec3 tint = vec3(1.0);
uniform float wave = 0.0;                        // the flag's cloth ripples, more the further from the pole
varying vec3 lit;

void vertex() {
	VERTEX.z += wave * sin(TIME * 4.5 - VERTEX.x * 8.0) * VERTEX.x * 0.13;
	lit = COLOR.rgb * tint * daylight(normalize(MODEL_NORMAL_MATRIX * NORMAL), UV.x);
}

void fragment() { ALBEDO = lit; }
