shader_type spatial;
// The dance floor: glowing tiles, worked out from where they are. A slow ring of light spreads from the middle, one in eight
// beats, and each tile only ever swells and fades: nothing flashes. It's a little see-through, so that the dancers'
// reflections, which are really upside-down dancers under the floor, can be seen in it.
render_mode unshaded, shadows_disabled, depth_draw_always, blend_mix;
global uniform vec3 theme;
global uniform float ice;
global uniform float night;
global uniform float beat;
uniform float mirror = 0.16;
uniform vec4 spot = vec4(0.0, 0.0, 1.2, 1.0);    // the pool of light: x, z, how wide, how bright
uniform float tiles = 1.0;       // 0: plain, for the slowest
varying vec2 p;

void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }

float rnd(vec2 q) { return fract(sin(dot(q, vec2(12.71, 31.17))) * 437.5); }

void fragment() {
	const float S = 0.92;
	vec2 g = p / S + vec2(0.5);
	vec2 id = floor(g), f = abs(fract(g) - 0.5);
	float far = length(id * vec2(1.0, 0.9));
	float h = rnd(id);
	float wave = 0.5 + 0.5 * sin(far * 1.05 - beat * 0.7854 + h * 1.4);
	vec3 warm = mix(vec3(0.96, 0.72, 0.28), vec3(0.88, 0.36, 0.30), step(0.5, fract(h * 7.0)));
	vec3 cool = mix(theme * 1.35, vec3(0.30, 0.72, 0.66), step(0.72, fract(h * 13.0)));
	vec3 lamp = mix(cool, warm, step(0.60, fract(h * 3.7)));
	vec3 dark = theme * 0.34 + vec3(0.035, 0.02, 0.05);
	vec3 c = mix(dark, lamp, 0.26 + 0.60 * wave * wave);
	float edge = smoothstep(0.435, 0.450, max(f.x, f.y));
	c += 0.10 * smoothstep(0.02, 0.40, f.y) * (1.0 - edge) * lamp;    // a bevel of light round each lamp
	c = mix(c, theme * 0.16 + vec3(0.05, 0.03, 0.05), edge);
	float pool = 1.0 - smoothstep(spot.z * 0.80, spot.z, length((p - spot.xy) * vec2(1.0, 1.25)));
	c = mix(c, c * 1.18 + vec3(0.17, 0.15, 0.11), pool * spot.w * (1.0 - ice) * (1.0 - night * 0.55));
	vec3 cold = mix(vec3(0.62, 0.85, 0.95), vec3(0.93, 0.99, 1.0), 0.35 * h + 0.55 * step(0.93, sin(p.x * 5.1 + p.y * 2.3) * sin(p.y * 4.3 - p.x * 1.7) + 0.35) + 0.2);
	c = mix(c, mix(cold, vec3(0.45, 0.72, 0.86), edge * 0.7), ice * 0.92);
	c = mix(c, c * vec3(0.20, 0.23, 0.46) + vec3(0.03, 0.04, 0.12) + vec3(0.10, 0.14, 0.24) * pool, night);
	ALBEDO = c;
	ALPHA = 1.0 - mirror * (1.0 - night * 0.5);
}
