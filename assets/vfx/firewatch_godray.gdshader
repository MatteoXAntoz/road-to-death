shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;
// Firewatch painterly volumetric golden sunbeam / godray shaft slicing through forest canopy!

uniform vec3 ray_color : source_color = vec3(1.0, 0.78, 0.38);
uniform float intensity : hint_range(0.0, 1.0) = 0.18;

void fragment() {
	// Soft radial fade at left/right edges and smooth fade at top & ground ends
	float edge_x = sin(clamp(UV.x, 0.0, 1.0) * 3.14159265);
	float fade_y = smoothstep(0.0, 0.22, UV.y) * (1.0 - smoothstep(0.65, 1.0, UV.y));
	float fresnel = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.3);
	float shimmer = 0.88 + 0.12 * sin(TIME * 0.65 + UV.x * 6.0);
	float alpha = edge_x * edge_x * fade_y * fresnel * intensity * shimmer;
	ALBEDO = ray_color;
	ALPHA = clamp(alpha, 0.0, 0.45);
}
