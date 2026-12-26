shader_type spatial;
render_mode diffuse_toon, specular_disabled;
// Authentic Firewatch painterly stylized shader for trees, cliffs, bridges, train & city buildings:
// Smooth stylized diffuse bands, rich deep twilight teal-indigo shadows (never muddy black!),
// warm golden-apricot sunset rim-light, and subtle matte painterly finish.

uniform vec4 base_color : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_albedo_tex = false;
uniform vec3 emission_color : source_color = vec3(0.0, 0.0, 0.0);
uniform float emission_energy : hint_range(0.0, 12.0) = 0.0;
uniform vec3 shadow_tint : source_color = vec3(0.11, 0.24, 0.34);
uniform vec3 rim_color : source_color = vec3(1.0, 0.68, 0.32);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.24;
uniform float roughness_val : hint_range(0.0, 1.0) = 0.88;
uniform float foliage_sway : hint_range(0.0, 0.25) = 0.0;

void vertex() {
	if (foliage_sway > 0.001) {
		vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float h_factor = clamp(VERTEX.y * 0.12, 0.0, 1.8);
		float wave = sin(TIME * 1.15 + wp.x * 0.23 + wp.z * 0.19) * foliage_sway * h_factor;
		VERTEX.x += wave;
		VERTEX.z += wave * 0.55;
	}
}

void fragment() {
	vec4 tex_c = use_albedo_tex ? texture(albedo_tex, UV) : vec4(1.0);
	ALBEDO = base_color.rgb * tex_c.rgb;
	ROUGHNESS = roughness_val;
	METALLIC = 0.0;
	if (emission_energy > 0.001) {
		EMISSION = emission_color * emission_energy;
	}
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	// Soft painterly 2-band Firewatch ramp: sunlit warm half vs rich teal-indigo shadow half
	float lit_band = smoothstep(-0.10, 0.26, ndl) * ATTENUATION;
	float mid_band = smoothstep(-0.35, 0.05, ndl) * 0.35;
	vec3 shadow_col = ALBEDO * shadow_tint * 0.78;
	vec3 warm_col = ALBEDO * LIGHT_COLOR * (0.42 + 0.88 * lit_band);
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.8);
	vec3 rim = rim_color * fresnel * lit_band * rim_strength;
	DIFFUSE_LIGHT += mix(shadow_col, warm_col, clamp(lit_band + mid_band * 0.35, 0.0, 1.0)) + rim;
}
