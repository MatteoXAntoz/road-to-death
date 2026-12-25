shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;

uniform vec4 glass_tint : source_color = vec4(0.32, 0.40, 0.48, 0.28);
uniform float rain_speed : hint_range(0.1, 3.0) = 0.9;
uniform float wetness : hint_range(0.0, 1.0) = 0.65;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = UV * vec2(12.0, 4.0);
	uv.y += TIME * rain_speed;
	vec2 cell = floor(uv);
	vec2 f = fract(uv) - 0.5;
	float h = hash21(cell);
	float streak = smoothstep(0.16, 0.02, abs(f.x - (h - 0.5) * 0.6)) * smoothstep(0.45, -0.35, f.y) * step(0.55, h);
	ALBEDO = mix(glass_tint.rgb, vec3(0.75, 0.80, 0.85), streak * wetness * 0.6);
	ROUGHNESS = mix(0.22, 0.06, streak * wetness);
	METALLIC = 0.12;
	ALPHA = clamp(glass_tint.a + streak * 0.28 * wetness, 0.0, 0.85);
}
