shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "fixed.gdshaderinc"
varying vec3 lit;

void vertex() {
	lit = COLOR.rgb * (daylight(normalize(NORMAL)) + UV.y);
}

void fragment() { ALBEDO = lit; }
