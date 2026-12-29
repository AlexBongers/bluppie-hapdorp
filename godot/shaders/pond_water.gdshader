shader_type spatial;
render_mode blend_mix, specular_schlick_ggx;

// world_theme: 0 = Dutch Canal Turquoise, 1 = Strawberry Milkshake Lagoon, 2 = Endless Tropical Ocean!
uniform int world_theme = 0;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float amp = world_theme == 2 ? 0.055 : 0.025;
	VERTEX.y += sin(v_world_pos.x * 0.9 + TIME * 2.0) * amp + cos(v_world_pos.z * 1.1 + TIME * 1.6) * (amp * 0.8);
}

void fragment() {
	vec2 uv = v_world_pos.xz;
	float w1 = sin(uv.x * 1.6 + TIME * 2.0) * cos(uv.y * 1.8 - TIME * 1.5);
	float w2 = sin((uv.x + uv.y) * 2.8 - TIME * 2.6);
	float shimmer = smoothstep(0.45, 0.94, (w1 + w2) * 0.5 + 0.5);

	vec3 col;
	float alpha = 0.84;

	if (world_theme == 1) {
		// Creamy Strawberry Milkshake Lagoon with sweet vanilla swirls!
		vec3 shake_deep = vec3(0.94, 0.48, 0.68);
		vec3 shake_cream = vec3(1.0, 0.84, 0.92);
		float swirl = smoothstep(0.35, 0.85, sin(length(uv - vec2(-25.0, 4.0)) * 1.1 - TIME * 1.6 + atan(uv.y - 4.0, uv.x + 25.0) * 2.0) * 0.5 + 0.5);
		col = mix(shake_deep, shake_cream, shimmer * 0.45 + swirl * 0.35);
		alpha = 0.90;
	} else if (world_theme == 2) {
		// Endless Sparkling Tropical Turquoise Ocean with rolling white surf around the island!
		float r_c = length(uv);
		float ang = atan(-uv.y, uv.x);
		float shore_r = 46.5 + 4.0 * sin(ang * 3.0 + 0.6) + 2.6 * cos(ang * 2.0 - 0.5);
		float deep_t = smoothstep(shore_r - 2.0, shore_r + 22.0, r_c);
		vec3 lagoon = vec3(0.10, 0.78, 0.88);
		vec3 deep_sea = vec3(0.03, 0.42, 0.76);
		col = mix(lagoon, deep_sea, deep_t);
		col = mix(col, vec3(0.55, 0.96, 1.0), shimmer * 0.42);
		// Surf foam band near island shoreline & west pirate cove!
		float shore_band = 1.0 - smoothstep(0.0, 5.2, abs(r_c - (shore_r - 2.2) + w1 * 1.1));
		float cove_d = length((uv - vec2(-26.0, -6.0)) * vec2(0.72, 0.85));
		float cove_foam = smoothstep(6.2, 9.5, cove_d + w1 * 0.4) * (1.0 - smoothstep(9.5, 11.5, cove_d));
		col = mix(col, vec3(0.96, 0.99, 1.0), clamp(shore_band * 0.65 + cove_foam * 0.65, 0.0, 0.85));
		alpha = mix(0.84, 0.96, deep_t);
	} else {
		// Clear Turquoise Dutch Canal & Duck Pond
		vec3 water_deep = vec3(0.12, 0.64, 0.84);
		vec3 water_bright = vec3(0.36, 0.86, 0.96);
		col = mix(water_deep, water_bright, shimmer * 0.62);
	}

	ALBEDO = col;
	ROUGHNESS = 0.09;
	METALLIC = 0.05;
	ALPHA = alpha;
}
