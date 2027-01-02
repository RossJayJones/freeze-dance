shader_type spatial;
// The jet from the hose: a flat ribbon, bent into an arc from one place to another and always turned to the camera
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, skip_vertex_transform;
uniform vec3 from = vec3(0.0);
uniform vec3 to = vec3(1.0);
uniform float rise = 1.2;
uniform float along = 1.0;     // how much of it has come out
uniform sampler2D lump : filter_linear, repeat_enable;

vec3 path(float u) { return mix(from, to, u) + vec3(0.0, rise * 4.0 * u * (1.0 - u), 0.0); }

void vertex() {
	float u = UV.x * along;
	vec3 a = (VIEW_MATRIX * vec4(path(u), 1.0)).xyz;
	vec3 b = (VIEW_MATRIX * vec4(path(u + 0.02), 1.0)).xyz;
	vec2 d = normalize((b - a).xy);
	a.xy += vec2(-d.y, d.x) * (UV.y - 0.5) * mix(0.16, 0.95, u);
	VERTEX = a;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float y = abs(UV.y * 2.0 - 1.0);
	float l = texture(lump, vec2(UV.x * 1.3 - TIME * 1.5, UV.y * 0.35)).r;
	float l2 = texture(lump, vec2(UV.x * 3.1 - TIME * 2.3, UV.y * 0.9)).r;
	float d = 1.0 - y + (l - 0.5) * 0.8 * UV.x + (l2 - 0.5) * 0.5;
	ALBEDO = mix(vec3(0.42, 0.68, 0.84), vec3(0.95, 0.99, 1.0), smoothstep(0.35, 0.60, d * 0.6 + l2 * 0.35));
	ALPHA = smoothstep(0.12, 0.34, d) * 0.92;
}
