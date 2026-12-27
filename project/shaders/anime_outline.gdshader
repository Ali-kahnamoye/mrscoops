shader_type spatial;
// v25: inverted-hull ink outline for the anime character
render_mode unshaded, cull_front, shadows_disabled;

uniform vec4 outline_color : source_color = vec4(0.03, 0.03, 0.05, 1.0);
uniform float outline_width = 0.018;

void vertex() {
	VERTEX += NORMAL * outline_width;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
