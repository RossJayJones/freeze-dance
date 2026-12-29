shader_type spatial;
// The sea fills the screen, so it has to be nearly free: two looks at one small painted picture, sliding past each other,
// and the faint squares that the ship sails by.
render_mode unshaded, shadows_disabled, cull_disabled;
global uniform sampler2D paint : filter_linear_mipmap, repeat_enable;
uniform vec3 pale = vec3(0.392, 0.678, 0.678);
uniform vec3 deep = vec3(0.302, 0.565, 0.588);
uniform float squares = 0.030;
varying vec2 at;
varying vec4 uv;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	uv = vec4(at * 0.11 + vec2(TIME * 0.006, TIME * 0.003), at * 0.23 + vec2(-TIME * 0.008, TIME * 0.005));
}

void fragment() {
	float a = texture(paint, uv.xy).r;
	float b = texture(paint, uv.zw).g;
	vec2 q = floor(at);
	float odd = abs(mod(q.x + q.y, 2.0)) - 0.5;
	float t = a * 0.75 + b * 0.45 - 0.1;
	ALBEDO = mix(deep, pale, t) + odd * squares + vec3(0.10, 0.11, 0.10) * smoothstep(0.62, 0.70, b * 0.6 + a * 0.4);
}
