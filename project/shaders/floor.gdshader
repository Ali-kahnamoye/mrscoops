shader_type spatial;
// Worn industrial floor v2: old vinyl tiles with per-tile tone shifts, seams, expansion joints,
// dirt pooled in worn patches, scuff streaks, wet patches (low roughness) — plus a procedural
// height field converted to a bump normal with screen-space derivatives (no textures needed).

uniform vec3 base_color : source_color = vec3(0.27, 0.28, 0.30);
uniform vec3 dirt_color : source_color = vec3(0.055, 0.055, 0.052);
uniform vec3 seam_color : source_color = vec3(0.032, 0.035, 0.04);
uniform float tile = 1.25;
uniform float bump = 0.9;
uniform float pom = 1.0;         // parallax-occlusion strength gate (0 = flat)
uniform float pom_scale = 0.085; // metres of relief travel at grazing view
uniform int pom_steps = 6;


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

// height proxy for parallax occlusion mapping (0..1)
float floor_height(vec2 p) {
	return clamp(fbm(p * 0.85) * 0.85 + 0.15, 0.0, 1.0);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wp.xz;
	if (pom > 0.5) {
		// world-space POM: march the view ray over the procedural height field
		vec3 wpos = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 vd = normalize(wpos - CAMERA_POSITION_WORLD);
		vec2 ray = (vd.xz / max(-vd.y, 0.32)) * pom_scale;
		float depth = 0.0;
		float hh = floor_height(p);
		for (int i = 0; i < pom_steps; i++) {
			if (depth >= hh) { break; }
			p -= ray / float(pom_steps);
			depth += 1.0 / float(pom_steps);
			hh = floor_height(p);
		}
	}
	vec2 tc = floor(p / tile);
	float trand = hash21(tc);
	float chk = mod(tc.x + tc.y, 2.0);
	float big = fbm(p * 0.11);
	float mid = fbm(p * 0.48 + 7.0);
	float fine = vnoise(p * 7.0);

	vec3 c = base_color * (0.80 + 0.42 * big) * (0.88 + 0.24 * mid);
	c *= 0.94 + 0.12 * fine;
	c *= mix(0.93, 1.06, trand) * (1.0 + 0.05 * chk);

	// dirt pooled in worn patches
	float stain = smoothstep(0.52, 0.78, fbm(p * 0.31 + 21.0));
	c = mix(c, dirt_color, stain * 0.62);

	// tile seams
	vec2 g = abs(fract(p / tile) - 0.5);
	float seam = smoothstep(0.486, 0.498, max(g.x, g.y));
	c = mix(c, seam_color, seam * 0.58);

	// expansion joint every 5 m
	vec2 gj = abs(fract(p / 5.0) - 0.5);
	float joint = smoothstep(0.493, 0.4995, max(gj.x, gj.y));
	c = mix(c, seam_color * 0.8, joint * 0.65);

	// scuff streaks along the direction of travel
	float scuff = smoothstep(0.60, 0.82, vnoise(vec2(p.x * 0.22, p.y * 3.4) + 3.0));
	c = mix(c, c * 1.22, scuff * 0.28);

	// wet patches: darker + glossy (catch the spot lights)
	float wet = smoothstep(0.58, 0.80, fbm(p * 0.23 + 31.0));
	c = mix(c, c * 0.70, wet * 0.55);

	// cracks
	float crack = smoothstep(0.90, 0.965, 1.0 - abs(fbm(p * 1.7 + 13.0) - 0.5) * 2.0);
	c = mix(c, seam_color, crack * 0.5);

	ALBEDO = c;
	float rough = clamp(0.62 + 0.28 * mid - 0.20 * stain, 0.45, 0.95);
	ROUGHNESS = mix(rough, 0.13, wet * 0.85);
	SPECULAR = mix(0.32, 0.55, wet);

	float h = -seam * 0.9 - joint * 1.3 - crack * 0.8 + fine * 0.20 - stain * 0.15;
	NORMAL = bump_normal(normalize(NORMAL), dFdx(VERTEX), dFdy(VERTEX), h + 0.5, bump);
}
