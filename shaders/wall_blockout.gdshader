shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec4 tint_color : source_color = vec4(0.92, 0.80, 0.82, 1.0);
uniform vec4 rim_color : source_color = vec4(0.86, 0.62, 0.56, 1.0);
uniform float pulse_speed : hint_range(0.0, 4.0) = 0.95;

void fragment() {
	vec2 uv = UV * vec2(1.0, 1.0);
	vec3 tex_col = texture(albedo_tex, uv).rgb * tint_color.rgb;
	vec3 n_map = texture(normal_tex, uv).rgb;

	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 2.8);
	float pulse = 0.94 + 0.06 * sin(TIME * pulse_speed + UV.y * 2.0);

	ALBEDO = tex_col * pulse;
	NORMAL_MAP = n_map;
	NORMAL_MAP_DEPTH = 1.2;
	METALLIC = 0.02;
	ROUGHNESS = 0.42;
	SPECULAR = 0.44;
	CLEARCOAT = 0.36;
	CLEARCOAT_ROUGHNESS = 0.28;
	EMISSION = rim_color.rgb * fresnel * 0.14 + tex_col * 0.03;
	SSS_STRENGTH = 0.25;
}
