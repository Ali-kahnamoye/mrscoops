shader_type spatial;
// Old painted industrial wall v2: per-zone tint, per-panel tone shifts, block courses,
// water streaks, floor grime, chipped paint, dado band with a highlight edge, a rivet rail
// and a rubber skirting board. Relief comes from a procedural height field -> derivative bump.

uniform vec3 base_color : source_color = vec3(0.40, 0.45, 0.44);
uniform vec3 grime_color : source_color = vec3(0.15, 0.15, 0.14);
uniform vec3 trim_color : source_color = vec3(0.05, 0.055, 0.06);
uniform float bump = 0.8;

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
	for (int i = 0; i < 4; i++) {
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
	// x-axis of the "wall space" runs along the wall surface
	float along = wp.x + wp.z;
	float patch = fbm(vec2(along, wp.y) * 0.55 + 11.0);
	float prand = hash21(vec2(floor(along / 1.25), floor(max(wp.y, 0.0) / 1.2)));

	vec3 c = base_color * (0.90 + 0.36 * patch);
	c *= mix(0.93, 1.06, prand);

	// vertical water streaks
	float strk = smoothstep(0.50, 0.86, fbm(vec2(along * 1.35 + 4.0, wp.y * 0.07)));
	c = mix(c, grime_color, strk * 0.32);

	// grime gradient near the floor
	float low = smoothstep(0.72, 0.04, wp.y);
	c = mix(c, grime_color, low * 0.42);

	// chipped paint patches
	float chip = smoothstep(0.71, 0.75, fbm(vec2(along, wp.y) * 1.15 + 3.0));
	c = mix(c, c * 0.70, chip * 0.46);

	// panel seams every 1.25 m
	float sx = abs(fract(along / 1.25) - 0.5);
	float seam = smoothstep(0.492, 0.499, sx);
	c *= 1.0 - 0.30 * seam;

	// horizontal block courses every 1.2 m (above the skirting)
	float sy = abs(fract(wp.y / 1.2 + 0.02) - 0.5);
	float hseam = smoothstep(0.494, 0.4995, sy) * smoothstep(0.16, 0.22, wp.y);
	c *= 1.0 - 0.20 * hseam;

	// faded dado band at 1.05 m with a thin highlight edge above it
	float band = smoothstep(0.035, 0.0, abs(wp.y - 1.05));
	c = mix(c, c * 0.74, band * 0.55);
	float hi = smoothstep(0.014, 0.0, abs(wp.y - 1.10));
	c = mix(c, c * 1.28, hi * 0.35);

	// rivet rail at 2.42 m
	vec2 rq = vec2(fract(along / 0.42) - 0.5, (wp.y - 2.42) / 0.42);
	float riv = smoothstep(0.085, 0.045, length(rq));
	c = mix(c, c * 1.22, riv * 0.8);
	c = mix(c, c * 0.86, smoothstep(0.03, 0.0, abs(wp.y - 2.42)) * 0.5 * (1.0 - riv));

	// dark cap near the ceiling
	c = mix(c, c * 0.58, step(3.30, wp.y));

	// rubber skirting board at the very bottom
	c = mix(c, trim_color, step(wp.y, 0.15));

	ALBEDO = c;
	ROUGHNESS = clamp(0.82 + 0.12 * patch - 0.28 * riv, 0.55, 0.95);
	SPECULAR = mix(0.25, 0.5, riv);

	float h = -seam * 0.9 - hseam * 0.6 + riv * 1.0 - chip * 0.35 - low * 0.2 + hi * 0.4;
	NORMAL = bump_normal(normalize(NORMAL), dFdx(VERTEX), dFdy(VERTEX), h + 0.5, bump);
}
