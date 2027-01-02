shader_type spatial;
render_mode ambient_light_disabled;
// Whatever moves and catches the sun and its shadows: the vehicles and the people. One shader, as each extra one takes the TV a
// second or more to get ready. A vehicle is one mesh: this turns its wheels and lights its lamps.
#include "sun.gdshaderinc"
#include "sway.gdshaderinc"
uniform float roll = 0.0;      // how far the wheels have turned
uniform float hub = 0.5;       // how high their middles are
uniform vec2 beat = vec2(0.0); // how brightly the left and right emergency lamps glow
uniform float brake = 0.0;
uniform float dim = 1.0;       // less for those that aren't chosen
uniform float wave = 0.0;      // how far the arms swing
uniform float stride = 0.0;    // where the legs are in their swing,
uniform float reach = 0.0;     // how far they swing,
uniform float hip = 0.9;       // and how high up they begin
varying vec2 finish;
varying float steel;
varying float mist;

void vertex() {
	finish = UV;
	steel = 1.0 - COLOR.a;
	if (UV2.y > 50.0) {
		vec2 c = vec2(UV2.y - 100.0, hub);
		mat2 m = mat2(vec2(cos(roll), -sin(roll)), vec2(sin(roll), cos(roll)));
		VERTEX.xy = c + m * (VERTEX.xy - c);
		NORMAL.xy = m * NORMAL.xy;
	} else {
		VERTEX = swayed(VERTEX);
	}
	int part = int(UV2.x + 0.5);
	float on = part == 1 ? beat.x : (part == 2 ? beat.y : (part == 3 ? brake : -1.0));
	if (on >= 0.0) {
		COLOR.rgb = mix(COLOR.rgb * 0.45, mix(COLOR.rgb, vec3(1.0, 0.92, 0.80), 0.08) * 0.70, on);
		finish.y = on * 0.42;
	}
	if (part == 4) { VERTEX.z += wave * sin(TIME * 5.0 + VERTEX.x) * (VERTEX.y - 1.2); }
	if (part == 5 || part == 6) { VERTEX.z += sin(stride + (part == 5 ? 0.0 : PI)) * reach * max(0.0, hip - VERTEX.y); }
	COLOR.rgb *= dim;
	mist = haze(length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
}

void fragment() {
	vec3 c = COLOR.rgb;
	ALBEDO = c * (1.0 - steel * 0.55) * (1.0 - mist);
	METALLIC = 0.0;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	// metal and glass mirror a made-up evening: dark street, a warm band and a deep top
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	vec3 mirror = mix(mix(vec3(0.26, 0.20, 0.20), vec3(1.0, 0.80, 0.56), smoothstep(-0.12, 0.10, r.y)), vec3(0.34, 0.46, 0.62), smoothstep(0.20, 0.55, r.y));
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	vec3 sky = SKY_COLOUR * (0.86 + 0.14 * up) + vec3(0.06, 0.035, 0.01);
	EMISSION = c * (sky * (1.0 - steel * 0.55) + finish.y + mirror * steel * 0.55) + mirror * (f * 0.34 + 0.05) * finish.x * dim;
	EMISSION = mix(EMISSION, HAZE, mist);
}

void light() {
	float d = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += mix(clamp(d, 0.0, 1.0), smoothstep(0.0, 0.42, d), 0.6) * ATTENUATION * LIGHT_COLOR / PI;
	float h = clamp(dot(NORMAL, normalize(VIEW + LIGHT)), 0.0, 1.0);
	float s = pow(h, mix(10.0, 140.0, finish.x));
	SPECULAR_LIGHT += smoothstep(0.25, 0.6, s) * finish.x * ATTENUATION * LIGHT_COLOR / PI * 0.30;
}
