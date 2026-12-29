shader_type spatial;
render_mode specular_disabled;
uniform sampler2D dirt : source_color, filter_linear, repeat_disable;

void fragment() {
	ALBEDO = texture(dirt, UV).rgb;
	ROUGHNESS = 1.0;
}
