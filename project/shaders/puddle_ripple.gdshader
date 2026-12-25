shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_schlick_ggx;
// Melted ice-cream puddle (v12): animated ripples + screen-space refraction + glossy fresnel.
// Replaces the flat coloured cylinders of v11; colour is passed per puddle via `tint`.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.93, 0.85, 0.78);
uniform float wave_amp = 0.010;
uniform float wave_freq = 4.2;
uniform float wave_speed = 0.65;
uniform float refraction = 0.016;
uniform float gloss : hint_range(0.0, 1.0) = 0.06;
uniform float opacity : hint_range(0.0, 1.0) = 0.92;

varying vec3 wpos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1, 0)), f.x),
			   mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), f.x), f.y);
}

vec2 wave_slope(vec2 p, float t) {
	vec2 s = vec2(0.0);
	s.x += cos(p.x * wave_freq + t * wave_speed) * 0.5 * wave_freq;
	s.y += cos(p.y * wave_freq * 1.27 - t * wave_speed * 0.83) * 0.35 * wave_freq * 1.27;
	float e = 0.06;
	float n0 = vnoise(p * 1.6 + vec2(t * 0.15, -t * 0.11));
	float nx = vnoise((p + vec2(e, 0.0)) * 1.6 + vec2(t * 0.15, -t * 0.11));
	float ny = vnoise((p + vec2(0.0, e)) * 1.6 + vec2(t * 0.15, -t * 0.11));
	s += vec2(nx - n0, ny - n0) * 2.2 / e * 0.25;
	return s;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 slope = wave_slope(wpos.xz, TIME);
	vec2 g = -slope * wave_amp;
	vec3 refr = texture(screen_tex, SCREEN_UV + g * refraction).rgb;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = tint * 0.30;
	EMISSION = refr * 0.55 + refr * fres * 0.25;
	ROUGHNESS = gloss;
	METALLIC = 0.0;
	SPECULAR = 0.62;
	NORMAL_MAP = normalize(vec3(g.x * 6.0, g.y * 6.0, 1.0));
	NORMAL_MAP_DEPTH = 1.0;
	ALPHA = opacity;
}
