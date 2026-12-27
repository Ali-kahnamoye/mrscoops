shader_type spatial;
// v25: anime-styled player character (cel light bands + ink outline + warm rim) against the realistic plant
render_mode diffuse_toon, specular_disabled, cull_back;

uniform vec4 albedo : source_color = vec4(0.92, 0.85, 0.78, 1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 0.93, 0.80, 1.0);
uniform float rim_power = 2.6;
uniform float rim_amount = 0.55;
uniform float band_low = 0.10;
uniform float band_high = 0.22;

void fragment() {
	ALBEDO = albedo.rgb;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(band_low, band_high, ndl);      // hard cel step, soft edge of 0.12
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * lit * (1.0 / PI);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	SPECULAR_LIGHT += rim_color.rgb * fres * rim_amount * LIGHT_COLOR * ATTENUATION * lit;
}
