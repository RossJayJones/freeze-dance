shader_type spatial;
render_mode ambient_light_disabled;
#include "lit.gdshaderinc"
#include "crush.gdshaderinc"
// Everything solid that the sun and its shadows fall on. One shader for all of it, wrecks included, because each extra
// one takes the TV a second or more to get ready.
uniform vec3 tint[7]; // the truck's colours from the garage; UV2.x picks one, and 0 means the shape's own colour
uniform float gild = 0.0; // how much the truck's paint shines like metal
varying vec3 at;
varying float dent;

void vertex() {
	finish = UV;
	steel = 1.0 - COLOR.a;
	if (UV2.x > 0.5) {
		COLOR.rgb = tint[int(UV2.x + 0.5)];
		if (UV2.x < 2.5) { steel = gild; }
	}
	dent = 0.0;
	if (crush > 0.0) { VERTEX = squash(VERTEX, dent); }
	at = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (dent > 0.01) {
		vec3 facet = normalize(cross(dFdx(at), dFdy(at)));
		facet *= dot(facet, VIEW) < 0.0 ? -1.0 : 1.0;
		NORMAL = normalize(mix(NORMAL, facet, dent * 0.8));
	}
	vec3 c = COLOR.rgb;
	ALBEDO = c * (1.0 - steel * 0.55);
	METALLIC = 0.0;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	// steel mirrors a made-up sky: brown earth, a pale band and a deep top
	float up = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).y;
	vec3 mirror = mix(mix(vec3(0.40, 0.26, 0.17), vec3(1.0, 0.90, 0.72), smoothstep(-0.12, 0.10, up)), vec3(0.36, 0.55, 0.58), smoothstep(0.22, 0.5, up));
	EMISSION = c * (AMBIENT * (1.0 - steel * 0.55) + finish.y + f * 0.25 * finish.x + mirror * steel * 0.50);
}
