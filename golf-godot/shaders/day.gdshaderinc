// The sun never moves, so there are no real lights: each corner works out its own shade from the way it faces.
// Shapes carry their ambient shading in UV.x, and the ground has the scenery's shadows baked into a picture.
const vec3 SUN = vec3(-0.62, 0.71, 0.33);
const vec3 SUN_COLOUR = vec3(0.56, 0.50, 0.37);
const vec3 SKY_COLOUR = vec3(0.61, 0.64, 0.73);

vec3 daylight(vec3 n, float open) {
	vec3 shut = vec3(0.50, 0.46, 0.58);          // corners go cool and dark, never grey
	return (SKY_COLOUR + n.y * vec3(0.03, 0.02, 0.0) + SUN_COLOUR * max(dot(n, SUN), 0.0)) * mix(shut, vec3(1.0), open);
}
