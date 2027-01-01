shader_type spatial;
render_mode ambient_light_disabled;
#include "lit.gdshaderinc"
#include "crush.gdshaderinc"
// Everything solid that the sun and its shadows fall on. One shader for all of it, wrecks included, because each extra
// one takes the TV a second or more to get ready.
uniform vec3 tint[7]; // the truck's colours from the garage; UV2.x picks one, and 0 means the shape's own colour
uniform float gild = 0.0; // how much the truck's paint shines like metal
uniform float mud = 0.0;  // how much of it is under mud, from the quicksand
uniform vec2 mud_at = vec2(1.0, 0.0); // what its own height is worth in the truck's: times, and plus
varying vec3 own;
varying vec3 at;
varying float dent;

void vertex() {
	finish = UV;
	steel = 1.0 - COLOR.a;
	if (UV2.x > 0.5) {
		COLOR.rgb = tint[int(UV2.x + 0.5)];
		if (UV2.x < 2.5) { steel = gild; }
	}
	own = VERTEX;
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
	float shine = finish.x;
	float lamp = finish.y;
	float metal = steel;
	if (mud > 0.0) {
		// splats all over, in waves folded over each other: nearly solid low down, and only patches on top
		float high = own.y * mud_at.x + mud_at.y;
		float n = sin(own.x * 4.1 + 1.9 * sin(own.z * 3.3 + own.y * 1.7)) * sin(own.z * 4.7 + 1.6 * sin(own.x * 2.9 - own.y * 2.3));
		n += 0.45 * sin(own.x * 9.7 + own.y * 6.1 + 1.5 * sin(own.z * 7.3)) * sin(own.z * 10.9 - own.y * 5.3);
		// and drips, in streaks down the sides
		high += 0.24 * sin(own.x * 13.0 + 2.0 * sin(own.x * 5.0 + own.z * 4.0));
		float much = mix(-0.42, 1.25, smoothstep(2.05, 1.10, high)) * mud - 1.3 * (1.0 - mud);
		float m = smoothstep(-0.05, 0.05, much - n);
		// darker and wetter at its edge
		vec3 wet = mix(vec3(0.33, 0.20, 0.10), vec3(0.50, 0.34, 0.19), smoothstep(0.02, 0.35, much - n));
		c = mix(c, wet, m);
		shine = mix(shine, 0.5, m);
		lamp *= 1.0 - m;
		metal *= 1.0 - m;
	}
	ALBEDO = c * (1.0 - metal * 0.55);
	METALLIC = 0.0;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	// metal mirrors a made-up sky: brown earth, a pale band and a deep top
	float up = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).y;
	vec3 mirror = mix(mix(vec3(0.40, 0.26, 0.17), vec3(1.0, 0.90, 0.72), smoothstep(-0.12, 0.10, up)), vec3(0.36, 0.55, 0.58), smoothstep(0.22, 0.5, up));
	EMISSION = c * (AMBIENT * (1.0 - metal * 0.55) + lamp + f * 0.25 * shine + mirror * metal * 0.50);
}
