shader_type spatial;
render_mode diffuse_toon, specular_disabled;
// Authentic Firewatch painterly landscape shader:
// Warm sunlit golden-meadow grass on gentle slopes, deep pine-teal in forest hollows,
// chunky warm sandstone & cool slate-indigo cliffs on steep slopes, soft toon shading with teal shadows!

uniform vec3 grass_sun_color : source_color = vec3(0.58, 0.50, 0.20);
uniform vec3 grass_forest_color : source_color = vec3(0.16, 0.30, 0.20);
uniform vec3 cliff_warm_color : source_color = vec3(0.46, 0.33, 0.25);
uniform vec3 cliff_cool_color : source_color = vec3(0.18, 0.25, 0.32);
uniform vec3 trackbed_color : source_color = vec3(0.24, 0.22, 0.20);
uniform vec3 shadow_tint : source_color = vec3(0.11, 0.23, 0.31);
uniform vec3 rim_sun_color : source_color = vec3(1.0, 0.68, 0.34);

varying vec3 v_world_pos;
varying vec3 v_world_nrm;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float slope = 1.0 - clamp(v_world_nrm.y, 0.0, 1.0);
	float n_macro = vnoise(v_world_pos.xz * 0.045);
	float n_mid = vnoise(v_world_pos.xz * 0.18);
	float n_strata = vnoise(vec2(v_world_pos.x * 0.08 + v_world_pos.z * 0.08, v_world_pos.y * 0.45));

	// Meadow grass vs deeper forest floor variation
	float meadow_mask = smoothstep(0.32, 0.72, n_macro * 0.75 + n_mid * 0.25);
	float height_warm = smoothstep(-24.0, 10.0, v_world_pos.y);
	vec3 ground_col = mix(grass_forest_color, grass_sun_color, meadow_mask * (0.35 + 0.65 * height_warm));

	// Steep rock cliffs (Firewatch layered sandstone / twilight slate)
	vec3 cliff_col = mix(cliff_cool_color, cliff_warm_color, smoothstep(0.35, 0.72, n_strata));
	float cliff_mask = smoothstep(0.18, 0.46, slope);
	vec3 col = mix(ground_col, cliff_col, cliff_mask);

	// Subtle gravel embankment right along railway centerline (|x| < 5.0)
	float rail_mask = (1.0 - smoothstep(3.8, 5.8, abs(v_world_pos.x))) * smoothstep(-2.0, -0.3, v_world_pos.y);
	col = mix(col, trackbed_color, rail_mask * 0.82);

	ALBEDO = col;
	ROUGHNESS = 0.94;
	METALLIC = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	// Soft painterly Firewatch 2-step cel ramp (warm sunlit side vs rich teal-indigo shadow)
	float band = smoothstep(-0.08, 0.28, ndl) * ATTENUATION;
	vec3 lit = ALBEDO * LIGHT_COLOR * (0.35 + 0.95 * band);
	vec3 shd = ALBEDO * shadow_tint * 0.62;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * band;
	DIFFUSE_LIGHT += mix(shd, lit, band) + rim_sun_color * rim * 0.14;
}
