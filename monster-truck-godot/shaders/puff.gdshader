shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Dust: a lumpy cloud, lit from the top left, that is eaten away as it ages. INSTANCE_CUSTOM = (age 0..1, turn, seed, -)
uniform sampler2D lump : filter_linear, repeat_enable;
varying vec4 tint;
varying float age;
varying vec2 off;
varying float turn;

void vertex() {
	tint = COLOR;
	age = INSTANCE_CUSTOM.x;
	turn = INSTANCE_CUSTOM.y;
	off = vec2(INSTANCE_CUSTOM.z, INSTANCE_CUSTOM.z * 3.7);
	float s = INSTANCE_CUSTOM.w;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz * s, 0), vec4(INV_VIEW_MATRIX[1].xyz * s, 0), vec4(INV_VIEW_MATRIX[2].xyz * s, 0), MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec2 q = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p;
	float l = texture(lump, q * 0.32 + off).r;
	float d = 1.0 - length(p) + (l - 0.5) * 0.9;
	float cut = mix(0.12, 0.85, age * age);
	float a = smoothstep(cut, cut + 0.22, d);
	float top = smoothstep(-0.5, 0.7, -p.y * 0.7 - p.x * 0.5 + (l - 0.5) * 1.6);
	ALBEDO = (mix(tint.rgb * 0.74, min(tint.rgb * 1.16, vec3(1.0)), top));
	ALPHA = a * tint.a * (1.0 - age * 0.55);
}
