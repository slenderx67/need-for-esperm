shader_type spatial;
render_mode blend_add, depth_draw_never, cull_back, unshaded;

uniform vec4 shield_color : source_color = vec4(1.0, 0.52, 0.78, 1.0);
uniform vec4 edge_color : source_color = vec4(1.0, 0.92, 0.42, 1.0);
uniform float alpha_strength : hint_range(0.0, 1.0) = 0.62;

void fragment() {
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 2.0);
	float ripple = 0.85 + 0.15 * sin(TIME * 8.0 + VERTEX.y * 9.0);
	ALBEDO = mix(shield_color.rgb, edge_color.rgb, fresnel) * (1.1 + fresnel * 1.35) * ripple;
	ALPHA = clamp((0.14 + fresnel * 0.86) * alpha_strength, 0.0, 1.0);
}
