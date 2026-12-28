shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.95, 0.88, 1.0, 1.0);
uniform vec4 subsurface_color : source_color = vec4(0.86, 0.34, 0.92, 1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 0.32, 0.72, 1.0);
uniform float roughness_val : hint_range(0.0, 1.0) = 0.14;
uniform float clearcoat_val : hint_range(0.0, 1.0) = 1.0;
uniform float rim_power : hint_range(0.5, 8.0) = 2.6;
uniform float emission_boost : hint_range(0.0, 5.0) = 0.35;
uniform float boost_amount : hint_range(0.0, 1.0) = 0.0;
uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform float tail_pulse_speed : hint_range(0.0, 16.0) = 4.0;

void fragment() {
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, rim_power);

	float organic_pulse = 0.5 + 0.5 * sin(TIME * tail_pulse_speed + VERTEX.z * 3.5);
	vec3 sss = subsurface_color.rgb * (0.28 + 0.42 * (1.0 - ndv) + 0.15 * organic_pulse);
	vec3 boost_tint = vec3(1.0, 0.22, 0.35) * boost_amount * 1.4;
	vec3 flash_tint = vec3(1.0, 1.0, 1.0) * hit_flash * 1.6;

	ALBEDO = mix(base_color.rgb, sss, 0.25 + 0.2 * fresnel);
	METALLIC = 0.05;
	ROUGHNESS = mix(roughness_val, 0.05, boost_amount);
	SPECULAR = 0.75;
	CLEARCOAT = clearcoat_val;
	CLEARCOAT_ROUGHNESS = 0.08;
	EMISSION = rim_color.rgb * fresnel * (emission_boost + boost_amount * 1.8) + sss * 0.22 + boost_tint * 0.45 + flash_tint;
	SSS_STRENGTH = 0.65;
}
