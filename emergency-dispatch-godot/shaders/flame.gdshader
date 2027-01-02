shader_type spatial;
// A fire in four flat colours that licks upwards, like the paint on Monster truck's flames
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D lump : filter_linear, repeat_enable;
uniform float size = 1.0;
uniform float seed = 0.0;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz * s, 0.0), vec4(0.0, s, 0.0, 0.0), vec4(INV_VIEW_MATRIX[2].xyz * s, 0.0), vec4(o, 1.0));
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);           // y from 0 at its foot to 1
	float t = TIME * 0.55 + seed;
	float l = texture(lump, vec2(p.x * 0.30 + seed, p.y * 0.34 - t)).r - 0.5;
	float l2 = texture(lump, vec2(p.x * 0.75 - seed, p.y * 0.6 - t * 1.7)).r - 0.5;
	p.x += (l * 0.9 + l2 * 0.35) * p.y;
	// three tongues, the middle one tallest
	float top = 0.90 - 0.30 * abs(p.x) + 0.0;
	top = max(0.86 * (1.0 - pow(abs(p.x) / 0.42, 2.0)), max(0.62 * (1.0 - pow(abs(p.x + 0.42) / 0.34, 2.0)), 0.54 * (1.0 - pow(abs(p.x - 0.44) / 0.34, 2.0))));
	float d = (top - p.y + l * 0.45 + l2 * 0.22) * smoothstep(-0.02, 0.10, p.y + 0.06);
	d *= smoothstep(1.0, 0.7, abs(p.x));
	if (d < 0.02) discard;
	vec3 c = vec3(0.86, 0.24, 0.08);
	c = mix(c, vec3(0.98, 0.47, 0.10), step(0.10, d));
	c = mix(c, vec3(1.0, 0.73, 0.20), step(0.27, d));
	c = mix(c, vec3(1.0, 0.94, 0.66), step(0.48, d));
	ALBEDO = c;
	ALPHA = smoothstep(0.02, 0.05, d) * 0.97;
}
