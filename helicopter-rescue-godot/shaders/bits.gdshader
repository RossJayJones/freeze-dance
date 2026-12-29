shader_type spatial;
// Stars, dust and confetti: solid shapes in flat colour with an inked edge (the shape's own corners with no alpha). Puffs
// have a lit side and a shaded one.
render_mode unshaded, shadows_disabled, cull_disabled;
varying float ink;

void vertex() {
	ink = 1.0 - COLOR.a;
	COLOR.rgb *= mix(0.84, 1.0, smoothstep(-0.1, 0.25, dot(normalize(mat3(MODEL_MATRIX) * NORMAL), vec3(0.35, 0.85, 0.2))));
}

void fragment() { ALBEDO = mix(COLOR.rgb, vec3(0.169, 0.114, 0.086), step(0.5, ink)); }
