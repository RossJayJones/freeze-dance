shader_type canvas_item;
// The packed dirt, drawn once into a picture by dirt.gd. Broad and quiet, so that the truck, letters and tracks stand out.
uniform vec2 size = vec2(62.0, 37.0); // metres

float h1(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p), f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float a = 0.5, s = 0.0;
	for (int i = 0; i < 5; i++) { s += a * vn(p); p = p * 2.03 + 17.1; a *= 0.5; }
	return s;
}
float rut(vec2 p, float c, float w) { float d = abs(p.y - c); return smoothstep(w, w * 0.6, d); }
float height(vec2 p) {
	float h = fbm(p * 0.40) * 0.9 + fbm(p * 1.3) * 0.10;
	// grooves left by the grader, curving with the oval
	float r = length(p * vec2(0.52, 1.0));
	h += sin(r * 15.0 + fbm(p * 0.8) * 5.0) * 0.022 * smoothstep(0.35, 0.7, vn(p * 0.3 + 4.0));
	return h;
}

void fragment() {
	vec2 p = (UV - 0.5) * size;
	float e = 0.05;
	float h = height(p);
	vec2 g = vec2(height(p + vec2(e, 0)) - h, height(p + vec2(0, e)) - h) / e;
	float lit = clamp(dot(g, normalize(vec2(0.8, 0.45))) * 0.11, -0.085, 0.085);
	float big = fbm(p * 0.16 + 3.0);
	vec3 dark = vec3(0.590, 0.385, 0.245), mid = vec3(0.68, 0.458, 0.292), pale = vec3(0.755, 0.540, 0.352);
	vec3 c = mix(dark, mid, smoothstep(0.22, 0.5, big));
	c = mix(c, pale, smoothstep(0.48, 0.72, big) * 0.8);
	c = mix(c, dark, smoothstep(0.62, 0.35, fbm(p * 0.7 + 9.0)) * 0.16);
	// the racing oval, driven pale and smooth
	float r = length(p / (size * 0.5) * vec2(1.32, 1.42));
	c = mix(c, pale, exp(-pow((r - 0.92) * 5.5, 2.0)) * 0.38);
	c *= 1.0 + lit;
	// stones
	vec2 q = p * 2.3, ci = floor(q);
	vec2 o = vec2(h1(ci), h1(ci + 7.7)) * 0.6 + 0.2;
	float s = h1(ci + 3.1), rad = 0.05 + 0.10 * h1(ci + 9.0);
	if (s > 0.955) {
		vec2 d = q - ci - o;
		c = mix(c, c * 0.55, smoothstep(rad * 1.5, rad * 0.9, length(d - vec2(0.05, 0.04))));
		c = mix(c, mix(vec3(0.72, 0.62, 0.50), vec3(0.93, 0.85, 0.70), clamp(0.5 - (d.x + d.y) * 4.0, 0.0, 1.0)), smoothstep(rad, rad * 0.8, length(d)));
	}
	// darker, damper dirt against the walls
	vec2 w = size * 0.5 - abs(p);
	float edge = min(w.x, w.y) + fbm(p * 0.9) * 2.2;
	c = mix(c * vec3(0.62, 0.58, 0.56), c, smoothstep(2.2, 4.4, edge));
	COLOR = vec4(c, 1.0);
}
