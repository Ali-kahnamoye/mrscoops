shader_type spatial;
// Dark suspended-ceiling tiles v2: 0.62 m tiles with a faint metal grid, per-tile tone shifts,
// damp stains and sag, plus a bump normal derived from the height field.

uniform vec3 base_color : source_color = vec3(0.22, 0.225, 0.24);
uniform vec3 seam_color : source_color = vec3(0.03, 0.033, 0.038);
uniform vec3 grid_color : source_color = vec3(0.34, 0.35, 0.37);
uniform float tile = 0.62;
uniform float bump = 0.9;

varying vec3 wp;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		v += a * vnoise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

vec3 bump_normal(vec3 n, vec3 dpdx, vec3 dpdy, float h, float strength) {
	float dhdx = dFdx(h);
	float dhdy = dFdy(h);
	vec3 r1 = cross(dpdy, n);
	vec3 r2 = cross(n, dpdx);
	float det = dot(dpdx, r1);
	vec3 grad = sign(det) * (dhdx * r1 + dhdy * r2);
	return normalize(abs(det) * n - strength * det * grad);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wp.xz;
	float patch = fbm(p * 0.5 + 3.0);
	float trand = hash21(floor(p / tile));
	vec3 c = base_color * (0.72 + 0.56 * patch) * mix(0.90, 1.10, trand);

	vec2 g = abs(fract(p / tile) - 0.5);
	float seam = smoothstep(0.472, 0.484, max(g.x, g.y));
	float gap = smoothstep(0.500, 0.494, max(g.x, g.y)) * step(0.484, max(g.x, g.y));
	// metal T-bar grid with a dark shadow gap beside it
	c = mix(c, grid_color, seam * 0.62);
	c = mix(c, seam_color, gap * 0.6);

	// damp stains
	float st = smoothstep(0.55, 0.8, fbm(p * 0.24 + 17.0));
	c = mix(c, c * 0.52, st * 0.6);

	ALBEDO = c;
	ROUGHNESS = mix(0.92, 0.55, seam);
	SPECULAR = 0.22;

	float h = -seam * 1.1 - gap * 0.6 - st * 0.25 + patch * 0.1;
	NORMAL = bump_normal(normalize(NORMAL), dFdx(VERTEX), dFdy(VERTEX), h + 0.5, bump);
}
