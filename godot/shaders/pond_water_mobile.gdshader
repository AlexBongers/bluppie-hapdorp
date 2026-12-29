shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// Ultra-fast OPAQUE stylized Kirby water for mobile GPUs (Adreno 619):
// Zero alpha blending -> full hardware Early-Z rejection & zero ocean overdraw!
uniform int world_theme = 0;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float amp = world_theme == 2 ? 0.045 : 0.020;
	VERTEX.y += sin(v_world_pos.x * 0.9 + TIME * 2.0) * amp;
}

void fragment() {
	vec2 uv = v_world_pos.xz;
	float w1 = sin(uv.x * 1.5 + TIME * 2.0) * cos(uv.y * 1.7 - TIME * 1.5);
	float shimmer = smoothstep(0.35, 0.92, w1 * 0.5 + 0.5);
	vec3 col;

	if (world_theme == 1) {
		col = mix(vec3(0.95, 0.52, 0.72), vec3(1.0, 0.86, 0.94), shimmer * 0.65);
	} else if (world_theme == 2) {
		float r_c = length(uv);
		float deep_t = smoothstep(42.0, 68.0, r_c);
		col = mix(vec3(0.14, 0.82, 0.92), vec3(0.04, 0.46, 0.80), deep_t);
		col = mix(col, vec3(0.62, 0.97, 1.0), shimmer * 0.36);
		float foam = 1.0 - smoothstep(0.0, 4.5, abs(r_c - 44.5 + w1 * 1.2));
		col = mix(col, vec3(0.96, 0.99, 1.0), foam * 0.65);
	} else {
		col = mix(vec3(0.14, 0.68, 0.88), vec3(0.42, 0.90, 0.98), shimmer * 0.60);
	}

	ALBEDO = col;
	ROUGHNESS = 0.90;
}
