shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// Ultra-fast shared shader for ALL single-surface vertex-colored world props, buildings, trees & enemies!
// COLOR.rgb = baked albedo color, COLOR.a < 0.55 = glowing windows / gems / eye highlights!
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.88;
	float glow = step(COLOR.a, 0.55);
	EMISSION = COLOR.rgb * glow * 1.15;
}
