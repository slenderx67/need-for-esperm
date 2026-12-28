shader_type spatial;
render_mode blend_add, depth_draw_never, cull_back, unshaded;

uniform vec4 shield_color : source_color = vec4(0.32, 0.86, 0.48, 1.0);
uniform vec4 edge_color : source_color = vec4(0.76, 0.96, 0.56, 1.0);
uniform float alpha_strength : hint_range(0.0, 1.0) = 0.54;

void fragment() {
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 2.1);
	float ripple = 0.88 + 0.12 * sin(TIME * 7.0 + VERTEX.y * 8.0);
	ALBEDO = mix(shield_color.rgb, edge_color.rgb, fresnel) * (0.72 + fresnel * 0.85) * ripple;
	ALPHA = clamp((0.12 + fresnel * 0.78) * alpha_strength, 0.0, 1.0);
}
