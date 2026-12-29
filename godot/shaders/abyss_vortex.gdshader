shader_type spatial;
render_mode unshaded, cull_disabled;

uniform float activity : hint_range(0.0, 2.0) = 1.0;
uniform int world_theme = 0;

void fragment() {
	vec2 uv = (UV - vec2(0.5)) * 2.0;
	float r = length(uv);
	float ang = atan(uv.y, uv.x);

	float spiral = sin(ang * 5.0 + r * 9.5 - TIME * 3.6 * activity);
	float spiral2 = cos(ang * 3.0 - r * 7.0 - TIME * 2.4 * activity);
	float bands = smoothstep(-0.2, 0.85, spiral * 0.6 + spiral2 * 0.4);

	vec3 deep_void = vec3(0.04, 0.01, 0.12);
	vec3 mid_col = vec3(0.42, 0.16, 0.96);
	vec3 hi_col = vec3(0.18, 0.86, 1.0);

	if (world_theme == 1) {
		// Molten Chocolate & Caramel Swirl!
		deep_void = vec3(0.14, 0.05, 0.02);
		mid_col = vec3(0.62, 0.28, 0.09);
		hi_col = vec3(1.0, 0.76, 0.26);
	} else if (world_theme == 2) {
		// Swirling Tropical Ocean Whirlpool!
		deep_void = vec3(0.01, 0.10, 0.24);
		mid_col = vec3(0.06, 0.62, 0.84);
		hi_col = vec3(0.74, 0.98, 1.0);
	}

	vec3 col = mix(deep_void, mid_col, bands * smoothstep(0.05, 0.85, r));
	col = mix(col, hi_col, pow(bands, 3.0) * smoothstep(0.35, 0.95, r) * 0.78);
	col *= smoothstep(0.06, 0.35, r);
	col += mid_col * smoothstep(0.75, 1.0, r) * 0.45;

	ALBEDO = col * (1.2 + 0.4 * activity);
}
