shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform vec4 puddle_color : source_color = vec4(0.045, 0.058, 0.072, 0.82);
uniform float roughness : hint_range(0.01, 0.5) = 0.06;
uniform float metallic : hint_range(0.0, 1.0) = 0.14;
uniform float specular_strength : hint_range(0.0, 1.0) = 0.92;
uniform float ripple_scale : hint_range(1.0, 24.0) = 7.5;
uniform float ripple_speed : hint_range(0.1, 4.0) = 1.15;
uniform float ripple_strength : hint_range(0.0, 2.0) = 0.55;
uniform float edge_softness : hint_range(0.05, 0.6) = 0.26;
uniform float edge_mask_strength : hint_range(0.0, 1.0) = 1.0;

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

vec2 concentric_ripples(vec2 uv, float t, float scale) {
	vec2 p = uv * scale;
	vec2 cell = floor(p);
	vec2 local = fract(p) - 0.5;
	vec2 grad = vec2(0.0);

	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 offset = vec2(float(x), float(y));
			vec2 nb = cell + offset;
			float phase = hash12(nb);
			vec2 drop_center = offset + (hash22(nb) - 0.5) * 0.56;
			float life = fract(t + phase);

			vec2 delta = local - drop_center;
			float dist = length(delta);
			float front = life * 0.68;
			float ring_dist = dist - front;

			float zone = smoothstep(0.20, 0.0, abs(ring_dist)) * step(dist, front + 0.08);
			float fade = (1.0 - life) * smoothstep(0.0, 0.06, life);
			float wave = sin(ring_dist * 46.0) * zone * fade;

			vec2 dir = dist > 0.0001 ? (delta / dist) : vec2(0.0);
			grad += dir * wave;
		}
	}
	return grad;
}

void fragment() {
	vec2 g1 = concentric_ripples(UV, TIME * ripple_speed, ripple_scale);
	vec2 g2 = concentric_ripples(UV + vec2(0.37, 0.61), TIME * ripple_speed * 0.82 + 0.43, ripple_scale * 1.45);
	vec2 ripple_grad = g1 + g2 * 0.7;

	vec3 n_ts = normalize(vec3(-ripple_grad.x * ripple_strength, -ripple_grad.y * ripple_strength, 1.0));
	NORMAL_MAP = n_ts * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;

	float radial = length(UV - vec2(0.5)) * 2.0;
	float shape_noise = value_noise(UV * 4.5) * 0.28 + value_noise(UV * 9.0) * 0.12;
	float puddle_mask = 1.0 - smoothstep(1.0 - edge_softness, 1.0, radial - shape_noise + 0.18);
	float mask = mix(1.0, puddle_mask, edge_mask_strength);

	float fresnel = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 4.0);
	ALBEDO = puddle_color.rgb;
	METALLIC = metallic;
	ROUGHNESS = roughness;
	SPECULAR = specular_strength;
	ALPHA = clamp((puddle_color.a + fresnel * 0.14) * mask, 0.0, 0.96);
}
