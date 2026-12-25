shader_type canvas_item;
// Lens post-processing for Mr. Scoops (v12): vignette + film grain + radial chromatic aberration.
// Drawn on a full-rect ColorRect in a CanvasLayer with layer = 4 (below the HUD at layer 5).
// Strength is driven from main.gd (_apply_graphics) so the Low preset hides the layer.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float vignette_strength : hint_range(0.0, 1.5) = 0.22;
uniform float vignette_softness : hint_range(0.05, 1.0) = 0.42;
uniform float grain_amount : hint_range(0.0, 0.2) = 0.022;
uniform float grain_speed : hint_range(0.0, 60.0) = 24.0;
uniform float chroma : hint_range(0.0, 0.02) = 0.0012;
uniform vec3 tint : source_color = vec3(1.0, 1.0, 1.0);

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 dir = uv - vec2(0.5);
	float d = dot(dir, dir);
	vec3 col;
	col.r = texture(screen_tex, uv + dir * chroma * d * 4.0).r;
	col.g = texture(screen_tex, uv).g;
	col.b = texture(screen_tex, uv - dir * chroma * d * 4.0).b;
	float n = hash12(floor(uv * vec2(1280.0, 720.0)) + floor(TIME * grain_speed));
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	col += (n - 0.5) * grain_amount * (1.0 - luma * 0.6);
	float v = smoothstep(0.85, vignette_softness, 1.0 - d * 2.0);
	col *= mix(1.0 - vignette_strength, 1.0, v) * tint;
	COLOR = vec4(col, 1.0);
}
