shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.92, 0.90, 0.92, 1.0);
uniform vec4 subsurface_color : source_color = vec4(0.76, 0.62, 0.72, 1.0);
uniform vec4 rim_color : source_color = vec4(0.96, 0.88, 0.92, 1.0);
uniform float roughness_val : hint_range(0.0, 1.0) = 0.34;
uniform float clearcoat_val : hint_range(0.0, 1.0) = 0.42;
uniform float rim_power : hint_range(0.5, 8.0) = 2.6;
uniform float rim_strength : hint_range(0.0, 2.0) = 0.28;
uniform float emission_boost : hint_range(0.0, 2.0) = 0.06;
uniform float boost_amount : hint_range(0.0, 1.0) = 0.0;
uniform float slow_amount : hint_range(0.0, 1.0) = 0.0;
uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform float tail_pulse_speed : hint_range(0.0, 16.0) = 4.0;

void fragment() {
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, rim_power);

	float organic_pulse = 0.5 + 0.5 * sin(TIME * tail_pulse_speed + VERTEX.z * 3.5);
	vec3 sss = subsurface_color.rgb * (0.14 + 0.24 * (1.0 - ndv) + 0.06 * organic_pulse);
	vec3 boost_tint = vec3(0.94, 0.76, 0.32) * boost_amount * 0.45;
	vec3 slow_tint = vec3(0.52, 0.80, 0.56) * slow_amount * 0.38;
	vec3 flash_tint = vec3(1.0, 0.94, 0.92) * hit_flash * 0.75;

	vec3 col = mix(base_color.rgb, sss, 0.14 + 0.12 * fresnel);
	col = mix(col, vec3(0.62, 0.84, 0.62), slow_amount * 0.35);

	ALBEDO = col;
	METALLIC = 0.06;
	ROUGHNESS = mix(roughness_val, 0.20, boost_amount);
	SPECULAR = 0.52;
	CLEARCOAT = clearcoat_val;
	CLEARCOAT_ROUGHNESS = 0.24;
	EMISSION = rim_color.rgb * fresnel * (rim_strength + boost_amount * 0.55)
		+ base_color.rgb * emission_boost
		+ boost_tint * 0.4
		+ slow_tint * 0.4
		+ flash_tint;
	SSS_STRENGTH = 0.28;
}
