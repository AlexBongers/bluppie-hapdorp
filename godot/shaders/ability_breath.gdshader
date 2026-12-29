shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

// Stylized Kirby Copy Ability Visual Shader:
// Note: CylinderMesh rotated -90 X has UV.y = 1.0 at Bluppie's mouth (bottom) and UV.y = 0.0 at far tip (top)!
// So t_out = 1.0 - UV.y goes 0.0 (mouth) -> 1.0 (far end)!

uniform int ability_mode = 0;
uniform float power : hint_range(0.0, 1.0) = 1.0;

void vertex() {
	if (ability_mode == 0) {
		float t_out = 1.0 - UV.y;
		float t = TIME * 14.0;
		float w = sin(VERTEX.y * 3.5 - t + VERTEX.x * 4.0) * 0.16 * t_out;
		VERTEX.x += w;
		VERTEX.z += cos(VERTEX.y * 3.2 - t * 1.15) * 0.16 * t_out;
	} else if (ability_mode == 2) {
		float pulse = sin(TIME * 26.0 + VERTEX.y * 8.0) * 0.03;
		VERTEX += NORMAL * pulse;
	}
}

void fragment() {
	float t_out = 1.0 - UV.y;
	if (ability_mode == 0) {
		// FIRE BREATH: Deep fiery orange-red tongues fanning cleanly OUTWARD from Bluppie's mouth!
		float flow = t_out * 4.2 - TIME * 7.2;
		float tongues = 0.5 + 0.5 * sin(UV.x * 31.4159 + sin(flow * 4.0) * 1.8);
		float flare = 0.5 + 0.5 * sin(flow * 9.5 + UV.x * 18.84);
		float heat = clamp(1.0 - t_out * 0.95 + tongues * 0.22, 0.0, 1.0);

		vec3 hot_core = vec3(1.0, 0.88, 0.30);
		vec3 flame_mid = vec3(1.0, 0.42, 0.06);
		vec3 flame_tip = vec3(0.92, 0.12, 0.04);
		vec3 col = mix(flame_tip, flame_mid, smoothstep(0.12, 0.60, heat));
		col = mix(col, hot_core, smoothstep(0.72, 0.98, heat));

		float fade = smoothstep(0.0, 0.12, t_out) * (1.0 - smoothstep(0.42, 0.96, t_out - tongues * 0.18));
		float alpha = clamp((0.32 + tongues * 0.40 + flare * 0.22) * fade * power, 0.0, 0.78);
		ALBEDO = col * 1.12;
		ALPHA = alpha;
	} else if (ability_mode == 1) {
		// ICE BLIZZARD BREATH: Rich sapphire-cyan frost swirls + sparkling white ice crystals!
		float flow = t_out * 4.5 - TIME * 5.6;
		float swirl = pow(0.5 + 0.5 * sin(UV.x * 25.13 + flow * 5.5), 2.0);
		float sparkle = pow(0.5 + 0.5 * sin(UV.x * 62.8 - TIME * 12.0) * cos(t_out * 28.0 - TIME * 9.0), 5.0);

		vec3 frost_white = vec3(0.88, 0.98, 1.0);
		vec3 ice_cyan = vec3(0.22, 0.78, 1.0);
		vec3 ice_deep = vec3(0.10, 0.44, 0.94);
		vec3 col = mix(ice_deep, ice_cyan, 0.40 + swirl * 0.55);
		col = mix(col, frost_white, clamp(sparkle * 1.1 + (1.0 - t_out) * 0.35, 0.0, 1.0));

		float fade = smoothstep(0.0, 0.12, t_out) * (1.0 - smoothstep(0.45, 0.96, t_out));
		float alpha = clamp((0.22 + swirl * 0.34 + sparkle * 0.38) * fade * power, 0.0, 0.66);
		ALBEDO = col * 1.08;
		ALPHA = alpha;
	} else {
		// SPARK PLASMA DOME: Crisp see-through electric cyan rim + crackling gold lightning arcs (Bluppie clearly visible inside!)
		float fresnel = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.2);
		float arc1 = pow(0.5 + 0.5 * sin(UV.x * 37.6 + TIME * 18.0 + sin(UV.y * 18.0 - TIME * 14.0) * 2.4), 9.0);
		float arc2 = pow(0.5 + 0.5 * cos(UV.y * 28.0 - TIME * 22.0 + sin(UV.x * 24.0 + TIME * 11.0) * 2.2), 9.0);
		float bolt = clamp(arc1 + arc2, 0.0, 1.0);

		vec3 plasma_cyan = vec3(0.20, 0.84, 1.0);
		vec3 bolt_gold = vec3(1.0, 0.90, 0.22);
		vec3 col = mix(plasma_cyan, bolt_gold, bolt);
		float alpha = clamp((fresnel * 0.38 + bolt * 0.58) * power, 0.0, 0.52);
		ALBEDO = col * 1.15;
		ALPHA = alpha;
	}
}
