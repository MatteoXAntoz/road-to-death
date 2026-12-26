shader_type spatial;
render_mode unshaded;
// Authentic Firewatch layered mountain-ridge silhouette shader:
// Soft painterly horizon bands shifting from deep twilight blue-teal to warm sunset peach/gold!

uniform vec3 base_cool : source_color = vec3(0.14, 0.26, 0.34);
uniform vec3 ridge_warm : source_color = vec3(0.74, 0.43, 0.31);
uniform vec3 sun_glow : source_color = vec3(1.0, 0.68, 0.34);
uniform vec3 sun_dir = vec3(-0.62, 0.24, 0.74);

varying vec3 v_world_pos;
varying vec3 v_world_nrm;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 sdir = normalize(sun_dir);
	vec3 view_dir = normalize(v_world_pos - CAMERA_POSITION_WORLD);
	float toward_sun = pow(max(dot(view_dir, sdir), 0.0), 2.2);
	float h_band = smoothstep(5.0, 88.0, v_world_pos.y);
	float dist_factor = smoothstep(180.0, 360.0, length(v_world_pos.xz - CAMERA_POSITION_WORLD.xz));
	float sun_face = clamp(dot(v_world_nrm, sdir) * 0.5 + 0.5, 0.0, 1.0);

	// Iconic Firewatch layered flat-atmospheric mountain silhouettes
	vec3 col = mix(base_cool, ridge_warm, clamp(dist_factor * 0.55 + toward_sun * 0.50, 0.0, 1.0));
	col = mix(col, sun_glow, clamp(toward_sun * (0.45 + 0.35 * (1.0 - h_band)), 0.0, 0.78));
	col *= 0.82 + 0.22 * sun_face;
	ALBEDO = col;
}
