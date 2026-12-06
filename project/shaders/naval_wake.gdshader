shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_burley, specular_schlick_ggx;

// ============================================================================
// SKY STRIKE 3D 3.0 — ANIMATED KELVIN V-WAKE & BOW FOAM SHADER
// Soft feathered bow spray wave + twin diverging Kelvin arms + churning
// turquoise-white stern propeller wash (1 quad per ship, zero particle spam!)
// UV.x: 0..1 across width (0.5 = ship centerline)
// UV.y: 0 = forward bow tip, 1 = far trailing stern fade
// ============================================================================

uniform float speed_factor = 1.0; // 0 = stationary, 1 = cruising

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void fragment() {
	float x = abs(UV.x - 0.5) * 2.0; // 0 = center, 1 = outer edge
	float y = UV.y;                  // 0 = bow, 1 = far tail
	float t = TIME * (0.75 + speed_factor * 1.15);

	float n1 = vnoise(vec2(UV.x * 16.0, y * 24.0 - t * 2.1));
	float n2 = vnoise(vec2(UV.x * 34.0 + 3.1, y * 48.0 - t * 3.4));
	float foam_n = n1 * 0.62 + n2 * 0.38;

	// Classic 19.5-deg Kelvin V-wake arms softened into turbulent breaking sea spray!
	float arm_x = mix(0.05, 0.88, clamp((y - 0.04) / 0.94, 0.0, 1.0));
	float arm_w = mix(0.075, 0.22, y);
	float v_arm = smoothstep(arm_w, 0.0, abs(x - arm_x) + (foam_n - 0.5) * 0.06) * smoothstep(0.02, 0.12, y) * (1.0 - smoothstep(0.46, 0.98, y));
	float v_wave = v_arm * (0.38 + 0.62 * foam_n) * (0.65 + 0.35 * sin((x - arm_x) * 28.0 - t * 3.2 + foam_n * 3.5));

	// Frothy white bow wave mustache at ship entry (y = 0.05..0.19)
	float bow_m = smoothstep(0.24, 0.05, x) * smoothstep(0.02, 0.08, y) * (1.0 - smoothstep(0.11, 0.24, y));

	// Churning central turquoise-white propeller wash trailing astern (y = 0.22..0.96)
	float prop_w = mix(0.13, 0.34, y);
	float prop_m = smoothstep(prop_w, 0.0, x) * smoothstep(0.19, 0.30, y) * (1.0 - smoothstep(0.44, 0.96, y));
	float prop_turb = prop_m * smoothstep(0.20, 0.78, foam_n);

	float total = clamp((v_wave * 0.68 + bow_m * 0.88 + prop_turb * 0.78) * (0.28 + 0.72 * speed_factor), 0.0, 0.86);
	float edge_fade = (1.0 - smoothstep(0.80, 1.0, x)) * smoothstep(0.0, 0.04, y) * (1.0 - smoothstep(0.78, 1.0, y));
	float alpha = total * edge_fade * 0.74;
	if (alpha < 0.015) discard;

	vec3 turq = vec3(0.24, 0.62, 0.70);
	vec3 white_f = vec3(0.92, 0.95, 0.98);
	float froth = smoothstep(0.30, 0.72, foam_n + bow_m * 0.45 + v_arm * 0.25);
	ALBEDO = mix(turq, white_f, froth);
	ROUGHNESS = mix(0.32, 0.72, froth);
	SPECULAR = 0.55;
	ALPHA = alpha;
}
