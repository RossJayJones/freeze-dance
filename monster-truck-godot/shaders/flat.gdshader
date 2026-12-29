shader_type spatial;
// Sparks, stars and confetti: plain colour, both sides
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float flutter = 0.0;

void fragment() { ALBEDO = (COLOR.rgb) * (1.0 - flutter * (1.0 - abs(NORMAL.y))); }
