shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back;

uniform vec4 highlight_color : source_color = vec4(0.85, 0.42, 0.18, 0.65);
uniform float pulse_speed : hint_range(0.5, 8.0) = 2.6;
uniform float rim_power : hint_range(0.5, 6.0) = 2.2;

void fragment() {
	float fresnel = pow(1.0 - max(dot(normalize(NORMAL), normalize(VIEW)), 0.0), rim_power);
	float pulse = 0.7 + 0.3 * sin(TIME * pulse_speed);
	ALBEDO = highlight_color.rgb;
	ALPHA = fresnel * highlight_color.a * pulse;
}
