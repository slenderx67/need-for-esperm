shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec4 tint_color : source_color = vec4(1.0, 0.90, 0.93, 1.0);
uniform vec4 flow_sheen : source_color = vec4(1.0, 0.62, 0.48, 1.0);
uniform float flow_speed : hint_range(0.0, 4.0) = 0.72;
uniform float wetness : hint_range(0.0, 1.0) = 0.88;
uniform float tile_v_scale : hint_range(0.1, 4.0) = 0.65;

void fragment() {
	vec2 base_uv = vec2(UV.x, UV.y * tile_v_scale);
	vec2 flow_uv = vec2(UV.x, UV.y * tile_v_scale * 1.4 - TIME * flow_speed * 0.22);

	vec3 tex_col = texture(albedo_tex, base_uv).rgb * tint_color.rgb;
	vec3 n1 = texture(normal_tex, base_uv).rgb;
	vec3 n2 = texture(normal_tex, flow_uv).rgb;

	float shimmer = smoothstep(0.58, 0.92, (n2.r + n2.g) * 0.5) * 0.22;

	ALBEDO = mix(tex_col, flow_sheen.rgb, shimmer * 0.35);
	NORMAL_MAP = mix(n1, n2, 0.32);
	NORMAL_MAP_DEPTH = 0.85;
	METALLIC = 0.04;
	ROUGHNESS = mix(0.32, 0.12, wetness * (0.55 + shimmer * 1.4));
	SPECULAR = 0.82;
	CLEARCOAT = wetness * 0.95;
	CLEARCOAT_ROUGHNESS = 0.10;
	EMISSION = tex_col * 0.10 + flow_sheen.rgb * shimmer * 0.16;
}
