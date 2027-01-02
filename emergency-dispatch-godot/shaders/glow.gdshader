shader_type spatial;
// Soft light in the air, and pools of it on the ground. Each is one small square that adds its colour: INSTANCE_CUSTOM.x is 1 for
// one that turns to face the camera, and 0 for one that lies where it's put. y: how hard its middle is.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
varying vec4 tint;
varying float hard;

void vertex() {
	tint = COLOR;
	hard = INSTANCE_CUSTOM.y;
	if (INSTANCE_CUSTOM.x > 0.5) {
		float s = length(MODEL_MATRIX[0].xyz);
		vec3 o = MODEL_MATRIX[3].xyz;
		o += normalize(INV_VIEW_MATRIX[3].xyz - o) * 0.45;
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz * s, 0.0), vec4(INV_VIEW_MATRIX[1].xyz * s, 0.0), vec4(INV_VIEW_MATRIX[2].xyz * s, 0.0), vec4(o, 1.0));
	}
}

void fragment() {
	float d = clamp(1.0 - length(UV * 2.0 - 1.0), 0.0, 1.0);
	ALBEDO = tint.rgb * (d * d * (1.0 - hard * 0.4) + smoothstep(0.72, 0.9, d) * hard) * tint.a;
}
