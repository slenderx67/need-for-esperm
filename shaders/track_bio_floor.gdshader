shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 deep_color : source_color = vec4(0.11, 0.045, 0.16, 1.0);
uniform vec4 ridge_color : source_color = vec4(0.28, 0.09, 0.29, 1.0);
uniform vec4 sheen_color : source_color = vec4(0.95, 0.28, 0.68, 1.0);
uniform float flow_speed : hint_range(0.0, 4.0) = 0.65;
uniform float wetness : hint_range(0.0, 1.0) = 0.85;

varying vec3 world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = world_pos.xz * 0.16;
	float flow = noise(uv + vec2(0.0, TIME * flow_speed * 0.35));
	float fine = noise(uv * 2.7 - vec2(TIME * flow_speed * 0.12, TIME * flow_speed * 0.25));
	float micro_grid = smoothstep(0.92, 0.98, abs(sin(world_pos.x * 1.1))) + smoothstep(0.92, 0.98, abs(sin(world_pos.z * 1.1)));
	micro_grid = clamp(micro_grid, 0.0, 1.0);

	float organic = mix(flow, fine, 0.45);
	vec3 col = mix(deep_color.rgb, ridge_color.rgb, organic);
	col = mix(col, sheen_color.rgb * 0.45, micro_grid * 0.16);

	ALBEDO = col;
	METALLIC = 0.12;
	ROUGHNESS = mix(0.42, 0.11, wetness * (0.4 + 0.6 * organic));
	SPECULAR = 0.85;
	CLEARCOAT = wetness * 0.9;
	CLEARCOAT_ROUGHNESS = 0.12;

	// Subtle procedural normal ripples so specular highlights feel wet & alive
	float h_x = noise(uv * 2.2 + vec2(0.08, TIME * flow_speed * 0.2)) - fine;
	float h_z = noise(uv * 2.2 + vec2(0.0, 0.08 + TIME * flow_speed * 0.2)) - fine;
	NORMAL_MAP = normalize(vec3(h_x * 1.6, h_z * 1.6, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.38;

	EMISSION = sheen_color.rgb * micro_grid * 0.08 + ridge_color.rgb * organic * 0.06;
}
