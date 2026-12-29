shader_type spatial;
// The course. One square of the map is one unit of UV, so every square's edges stay crisp at any size.
// COLOR.a says what it is: 1 grass, 0.75 sand, 0.5 water, 0.25 no squares (the rough, and the sides of the blocks).
render_mode unshaded, shadows_disabled;
#include "day.gdshaderinc"
uniform sampler2D light : filter_linear, repeat_disable;
uniform vec4 place = vec4(1.0);
uniform vec2 tee = vec2(-9.0);
uniform float up = 99.0;                         // seconds since the squares began to pop up
varying vec3 base;
varying vec3 side;
varying float kind;

void vertex() {
	kind = COLOR.a;
	base = COLOR.rgb;
	if (UV2.x > -50.0 && up < 6.0) {
		float u = clamp((up - 0.05 - distance(UV2, tee) * 0.055) / 0.38, 0.0, 1.0);
		float k = u - 1.0;
		VERTEX.y += (2.4 * k * k * k + 1.4 * k * k) * 2.2 - (u <= 0.0 ? 2.0 : 0.0);
	}
	side = daylight(NORMAL, UV.y < -5.0 ? UV.x : 1.0);
}

void fragment() {
	vec3 c = base;
	if (UV.y > -5.0) {
		vec2 l = texture(light, (UV + place.xy) / place.zw).rg;
		if (kind > 0.4) {
			vec2 f = abs(fract(UV) - 0.5);
			float edge = 0.5 - max(f.x, f.y);
			float w = max(fwidth(UV.x), fwidth(UV.y));
			if (kind < 0.6) {
				// water: small square glints that come and go, and foam along the bank
				vec2 q = floor(vec2(UV.x * 5.0 + sin(TIME * 0.5 + floor(UV.y * 10.0)) * 0.6, UV.y * 10.0));
				float n = fract(sin(dot(q, vec2(12.99, 78.23))) * 4375.85);
				c += vec3(0.16, 0.18, 0.17) * step(0.90, n) * (0.5 + 0.5 * sin(TIME * 1.7 + n * 60.0));
				float lap = l.g + 0.10 * sin(TIME * 1.4 + floor(UV.x * 5.0) * 1.7 + floor(UV.y * 5.0) * 2.3);
				c = mix(c, vec3(0.80, 0.93, 0.92), step(0.80, lap) * 0.75);
			}
			if (kind > 0.7 && kind < 0.8) {
				// sand: a few darker grains
				vec2 q = floor(UV * 14.0);
				c *= 1.0 - 0.10 * step(0.93, fract(sin(dot(q, vec2(12.99, 78.23))) * 4375.85));
			}
			// the groove round each square, with a light catching its upper left edge
			vec2 s = fract(UV);
			float groove = 1.0 - smoothstep(0.020, 0.020 + w, edge);
			float lip = (1.0 - smoothstep(0.050, 0.050 + w, min(s.x, 1.0 - s.y))) * (1.0 - groove);
			c *= 1.0 + 0.10 * lip;
			c *= 1.0 - (kind < 0.6 ? 0.20 : 0.27) * groove;
		}
		c *= mix(vec3(0.34, 0.36, 0.50), vec3(1.0), l.r);
	}
	ALBEDO = c * side;
}
