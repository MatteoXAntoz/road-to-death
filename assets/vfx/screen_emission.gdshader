shader_type spatial;

uniform vec4 screen_color : source_color = vec4(0.22, 0.42, 0.58, 1.0);
uniform float emission_strength : hint_range(0.0, 6.0) = 2.0;
uniform float flicker_amount : hint_range(0.0, 1.0) = 0.08;

void fragment() {
	float scan = 0.92 + 0.08 * sin(UV.y * 120.0 + TIME * 4.0);
	float flick = 1.0 - flicker_amount * (0.5 + 0.5 * sin(TIME * 27.0));
	ALBEDO = screen_color.rgb * 0.35;
	EMISSION = screen_color.rgb * emission_strength * scan * flick;
	ROUGHNESS = 0.18;
}
