shader_type spatial;
// Flat prints: numbers, dashed squares and soft shadows from the sheet art/flat/prints.png, four to a row.
// INSTANCE_CUSTOM.x says which, or `pick` when it isn't in a MultiMesh.
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;
uniform sampler2D prints : filter_linear_mipmap, repeat_disable;
uniform float pick = -1.0;
uniform float wave = 0.0;                        // on the flag: ripple with the cloth, this far along it
uniform float along = 0.0;
uniform vec4 ink : source_color = vec4(1.0);
varying vec2 at;
varying vec4 tint;

void vertex() {
	float k = floor((pick >= 0.0 ? pick : INSTANCE_CUSTOM.x) + 0.5);
	at = (vec2(mod(k, 4.0), floor(k / 4.0)) + clamp(UV, 0.004, 0.996)) / 4.0;
	tint = pick >= 0.0 ? ink : COLOR;
	float x = VERTEX.x + along;
	VERTEX.z += wave * sin(TIME * 4.5 - x * 8.0) * x * 0.13;
}

void fragment() {
	ALBEDO = tint.rgb;
	ALPHA = texture(prints, at).a * tint.a;
}
