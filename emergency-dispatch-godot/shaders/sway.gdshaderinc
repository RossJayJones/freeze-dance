// A vehicle's body moves on its springs; the wheels stay on the road. So whatever is higher up moves more.
uniform vec3 sway = vec3(0.0); // up, forward and sideways, in metres at the height of a roof

vec3 swayed(vec3 p) {
	float k = smoothstep(0.35, 2.6, p.y);
	return p + vec3(sway.y * k, sway.x * smoothstep(0.3, 0.9, p.y) , sway.z * k);
}
