shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

uniform vec4 color_inner : source_color = vec4(0.92, 0.98, 1.0, 0.48);
uniform vec4 color_outer : source_color = vec4(0.32, 0.84, 1.0, 0.14);
uniform float intensity : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	// t_out = 0 at Bluppie's mouth -> 1 at wide outer end; wind rushes INWARD (t_out -> 0)!
	float t_out = 1.0 - UV.y;
	float swirl = UV.x * 5.0 + t_out * 2.8 + TIME * 4.2;
	float ribbon = pow(0.5 + 0.5 * sin(swirl * 6.28318), 3.4);
	float streak = pow(0.5 + 0.5 * sin((t_out * 4.5 + TIME * 5.2) * 6.28318 + sin(UV.x * 18.84) * 0.5), 4.5);

	float fade_ends = smoothstep(0.02, 0.20, t_out) * (1.0 - smoothstep(0.45, 0.95, t_out));
	float fresnel = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.9);

	vec3 col = mix(color_outer.rgb, color_inner.rgb, ribbon * 0.65 + streak * 0.55);
	float alpha = (0.02 + ribbon * 0.22 + streak * 0.22 + fresnel * 0.11) * fade_ends * intensity;

	ALBEDO = col * 1.12;
	ALPHA = clamp(alpha, 0.0, 0.36);
}
