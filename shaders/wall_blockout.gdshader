shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 wall_base : source_color = vec4(0.24, 0.075, 0.24, 1.0);
uniform vec4 wall_top : source_color = vec4(0.62, 0.18, 0.52, 1.0);
uniform vec4 rim_accent : source_color = vec4(1.0, 0.32, 0.68, 1.0);
uniform float wall_height : hint_range(0.5, 10.0) = 2.6;

varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	float h = clamp(local_pos.y / wall_height, 0.0, 1.0);
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 3.0);

	float top_band = smoothstep(0.72, 1.0, h);
	vec3 col = mix(wall_base.rgb, wall_top.rgb, h * 0.78);

	ALBEDO = col;
	METALLIC = 0.08;
	ROUGHNESS = mix(0.32, 0.14, h);
	SPECULAR = 0.7;
	CLEARCOAT = 0.85;
	CLEARCOAT_ROUGHNESS = 0.16;
	EMISSION = rim_accent.rgb * (fresnel * 0.28 + top_band * 0.32);
}
