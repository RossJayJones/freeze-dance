shader_type spatial;
// The land. Its light is already in its colours, so this is as cheap as a picture gets. UV.x: how far, in metres, the wind
// moves it. UV.y: when a bulb twinkles.
render_mode unshaded, shadows_disabled;
global uniform vec4 wash;       // the helicopter: x, how strongly it blows, and z

void vertex() {
	if (UV.x > 0.0) {
		float s = sin(TIME * 1.3 + VERTEX.x * 0.7 + VERTEX.z * 0.4);
		float d = VERTEX.x - wash.x;
		float blow = wash.y * exp(-d * d * 0.06) * smoothstep(-20.0, -6.0, VERTEX.z);
		VERTEX.x += UV.x * (s * 0.22 + blow * (sign(d) * 1.5 + 0.4 * sin(TIME * 17.0 + d * 3.0)));
	}
	if (UV.y > 0.0) {
		COLOR.rgb *= mix(0.45, 1.0, 0.5 + 0.5 * sin(TIME * (2.2 + UV.y) + UV.y * 40.0));
	}
}

void fragment() { ALBEDO = COLOR.rgb; }
