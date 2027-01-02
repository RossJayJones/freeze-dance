shader_type spatial;
// The spotlight's beam over the chosen vehicle: a cone that's brightest where it's thickest, and fades towards the ground
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_back;
varying float high;

void vertex() { high = VERTEX.y / 9.5; }

void fragment() {
	float f = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.5);
	ALBEDO = vec3(1.0, 0.86, 0.58) * f * mix(0.06, 0.30, high * high);
}
