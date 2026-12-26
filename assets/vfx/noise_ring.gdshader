shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

uniform vec4 ring_color : source_color = vec4(0.96, 0.56, 0.22, 0.80);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float ring_thickness : hint_range(0.01, 0.35) = 0.075;
uniform float secondary_wave : hint_range(0.0, 1.0) = 0.48;

void fragment() {
	vec2 centered = UV * 2.0 - vec2(1.0);
	float dist = length(centered);

	float primary_r = mix(0.06, 0.94, progress);
	float primary_band = 1.0 - smoothstep(0.0, ring_thickness, abs(dist - primary_r));

	float echo_r = mix(0.02, 0.72, progress);
	float echo_band = (1.0 - smoothstep(0.0, ring_thickness * 0.75, abs(dist - echo_r))) * secondary_wave * step(0.10, progress);

	float edge_fade = 1.0 - smoothstep(0.86, 1.0, dist);
	float life_fade = smoothstep(0.0, 0.10, progress) * (1.0 - smoothstep(0.42, 1.0, progress));

	float alpha = clamp((primary_band + echo_band) * edge_fade * life_fade * ring_color.a, 0.0, 1.0);
	ALBEDO = ring_color.rgb;
	ALPHA = alpha;
}
