shader_type canvas_item;

uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform vec4 vignette_color : source_color = vec4(0.45, 0.05, 0.05, 1.0);

void fragment() {
	vec2 uv = UV - vec2(0.5);
	float dist = length(uv) * 1.45;
	float vig = smoothstep(0.35, 1.0, dist);
	COLOR = vec4(vignette_color.rgb, vig * intensity * 0.72);
}
