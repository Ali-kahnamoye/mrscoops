shader_type spatial;
render_mode unshaded, cull_disabled;
// v17: night view outside the factory windows (gradient + stars + moon + slow clouds + treeline)
uniform vec3 col_top : source_color = vec3(0.010, 0.016, 0.040);
uniform vec3 col_mid : source_color = vec3(0.028, 0.055, 0.110);
uniform vec3 col_low : source_color = vec3(0.085, 0.115, 0.180);
uniform vec3 moon_col : source_color = vec3(0.86, 0.90, 1.0);

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float h = 1.0 - UV.y;
	vec3 sky = mix(col_low, col_mid, smoothstep(0.0, 0.45, h));
	sky = mix(sky, col_top, smoothstep(0.45, 1.0, h));
	// stars
	vec2 g = floor(UV * vec2(150.0, 84.0));
	float st = step(0.9965, hash21(g));
	float tw = 0.55 + 0.45 * sin(TIME * 2.2 + hash21(g + 3.1) * 40.0);
	sky += vec3(st * tw) * smoothstep(0.18, 0.6, h) * 0.85;
	// moon + halo
	vec2 mc = vec2(0.66, 0.76);
	float md = distance(UV, mc);
	sky = mix(sky, moon_col * 1.5, smoothstep(0.082, 0.070, md));
	sky += moon_col * 0.22 * smoothstep(0.34, 0.0, md);
	// slow clouds
	float cl = sin(UV.x * 7.0 + TIME * 0.04 + sin(UV.y * 6.0 + UV.x * 2.5) * 1.4) * 0.5 + 0.5;
	sky = mix(sky, sky * vec3(1.22, 1.28, 1.42), cl * 0.45 * smoothstep(0.3, 0.95, h));
	// dark treeline / roofs silhouette
	float ridge = 0.14 + 0.055 * sin(UV.x * 21.0) + 0.03 * sin(UV.x * 53.0 + 1.3);
	sky = mix(sky, vec3(0.008, 0.010, 0.016), smoothstep(ridge + 0.025, ridge - 0.01, h));
	ALBEDO = sky;
}
