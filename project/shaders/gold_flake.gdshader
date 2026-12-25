shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
// v12: gold clearcoat with metallic flakes for the GOLDEN SCOOP secrets.
// Object-space cells keep the sparkle stuck to the mesh while it bobs and spins.

uniform vec3 base_color : source_color = vec3(0.86, 0.57, 0.10);
uniform vec3 flake_color : source_color = vec3(1.0, 0.93, 0.58);
uniform float flake_scale = 240.0;
uniform float flake_density = 0.05;
uniform float flake_strength : hint_range(0.0, 1.0) = 0.65;

varying vec3 obj_pos;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

void vertex() {
	obj_pos = VERTEX;
}

void fragment() {
	vec3 cell = floor(obj_pos * flake_scale);
	float r = hash31(cell);
	float flake = step(1.0 - flake_density, r);
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float glint = pow(1.0 - facing, 2.0) * 0.7 + 0.3;
	ALBEDO = mix(base_color, flake_color, flake * flake_strength);
	METALLIC = 0.95;
	ROUGHNESS = mix(0.20, 0.07, flake);
	CLEARCOAT = 1.0;
	CLEARCOAT_ROUGHNESS = 0.04;
	EMISSION = flake_color * flake * flake_strength * glint * 0.35;
	vec3 jitter = vec3(hash31(cell + 1.7), hash31(cell + 4.3), hash31(cell + 9.1)) - 0.5;
	NORMAL = normalize(NORMAL + jitter * flake * 0.30);
}
