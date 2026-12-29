shader_type spatial;
// The sky behind everything: a plain fade, painted on a sheet at the far end of the view
render_mode unshaded, shadows_disabled;
varying vec3 c;

void vertex() { c = COLOR.rgb; }

void fragment() { ALBEDO = c; }
