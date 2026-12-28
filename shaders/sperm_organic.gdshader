shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.98, 0.96, 1.0, 1.0);
uniform vec4 subsurface_color : source_color = vec4(1.0, 0.56, 0.76, 1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 0.88, 0.96, 1.0);
uniform float roughness_val : hint_range(0.0, 1.0) = 0.18;
uniform float clearcoat_val : hint_range(0.0, 1.0) = 0.95;
uniform float rim_power : hint_range(0.5, 8.0) = 2.4;
uniform float emission_boost : hint_range(0.0, 5.0) = 0.22;
uniform float boost_amount : hint_range(0.0, 1.0) = 0.0;
uniform float slow_amount : hint_range(0.0, 1.0) = 0.0;
uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform float tail_pulse_speed : hint_range(0.0, 16.0) = 4.0;

void fragment() {
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, rim_power);

	float organic_pulse = 0.5 + 0.5 * sin(TIME * tail_pulse_speed + VERTEX.z * 3.5);
	vec3 sss = subsurface_color.rgb * (0.20 + 0.36 * (1.0 - ndv) + 0.10 * organic_pulse);
	vec3 boost_tint = vec3(1.0, 0.78, 0.18) * boost_amount * 1.1;
	vec3 slow_tint = vec3(0.45, 0.96, 0.32) * slow_amount * 0.65;
	vec3 flash_tint = vec3(1.0, 1.0, 1.0) * hit_flash * 1.5;

	vec3 col = mix(base_color.rgb, sss, 0.18 + 0.15 * fresnel);
	col = mix(col, vec3(0.58, 0.95, 0.42), slow_amount * 0.45);

	ALBEDO = col;
	METALLIC = 0.05;
	ROUGHNESS = mix(roughness_val, 0.06, boost_amount);
	SPECULAR = 0.78;
	CLEARCOAT = clearcoat_val;
	CLEARCOAT_ROUGHNESS = 0.09;
	EMISSION = rim_color.rgb * fresnel * (emission_boost + boost_amount * 1.2) + sss * 0.14 + boost_tint * 0.38 + slow_tint + flash_tint;
	SSS_STRENGTH = 0.55;
}
