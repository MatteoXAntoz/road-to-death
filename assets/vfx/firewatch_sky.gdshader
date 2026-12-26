shader_type sky;
// Authentic Firewatch-inspired painterly sunset gradient sky with warm golden sun halo,
// coral-apricot horizon, dusty rose mid-band, deep twilight teal zenith, and soft painted clouds.

uniform vec3 top_color : source_color = vec3(0.09, 0.21, 0.30);
uniform vec3 mid_color : source_color = vec3(0.56, 0.32, 0.31);
uniform vec3 horizon_color : source_color = vec3(0.98, 0.56, 0.25);
uniform vec3 glow_color : source_color = vec3(1.0, 0.85, 0.45);
uniform vec3 sun_disc_color : source_color = vec3(1.0, 0.96, 0.78);
uniform vec3 ground_color : source_color = vec3(0.11, 0.17, 0.21);
uniform float sun_size : hint_range(0.01, 0.15) = 0.048;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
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
		v += a * noise2(p);
		p *= 2.05;
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float h = clamp(dir.y, -1.0, 1.0);

	// Painterly 3-stop Firewatch sky gradient
	float h_pos = clamp(h, 0.0, 1.0);
	vec3 sky_col = mix(horizon_color, mid_color, smoothstep(0.0, 0.26, h_pos));
	sky_col = mix(sky_col, top_color, smoothstep(0.18, 0.78, h_pos));

	// Warm sunset glow hugging the horizon toward the sun
	vec3 sun_dir = LIGHT0_ENABLED ? normalize(LIGHT0_DIRECTION) : normalize(vec3(-0.62, 0.24, 0.74));
	float sun_dot = max(dot(dir, sun_dir), 0.0);
	float wide_glow = pow(sun_dot, 3.0) * (1.0 - smoothstep(0.0, 0.62, h_pos));
	float tight_glow = pow(sun_dot, 24.0);
	float disc = smoothstep(cos(sun_size * 1.15), cos(sun_size * 0.72), sun_dot);

	sky_col += glow_color * wide_glow * 0.58;
	sky_col = mix(sky_col, glow_color * 1.35, clamp(tight_glow * 0.85, 0.0, 1.0));
	sky_col = mix(sky_col, sun_disc_color * 1.8, disc);

	// Soft painterly Firewatch banded sunset clouds
	if (dir.y > 0.02) {
		vec2 cuv = dir.xz / (dir.y + 0.16) * 0.85 + vec2(TIME * 0.0025, 0.0);
		float n = fbm(cuv * vec2(1.4, 2.6));
		float cloud = smoothstep(0.50, 0.74, n) * smoothstep(0.02, 0.18, dir.y) * (1.0 - smoothstep(0.55, 0.92, dir.y));
		vec3 cloud_lit = mix(vec3(0.42, 0.26, 0.30), vec3(1.0, 0.68, 0.38), pow(sun_dot, 1.6));
		sky_col = mix(sky_col, cloud_lit, cloud * 0.55);
	}

	// Ground hemisphere blends smoothly into warm horizon mist
	vec3 gcol = mix(horizon_color * 0.62, ground_color, smoothstep(0.0, 0.25, clamp(-h, 0.0, 1.0)));
	COLOR = mix(gcol, sky_col, smoothstep(-0.04, 0.03, h));
}
