shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform vec3 core_col : source_color = vec3(0.75, 0.92, 1.0);
uniform vec3 outer_col : source_color = vec3(1.0, 0.44, 0.08);
uniform vec3 diamond_col : source_color = vec3(1.0, 0.92, 0.68);
uniform float intensity = 3.2;
uniform float diamond_count = 5.5;
uniform float shimmer_amp = 0.045;

void vertex() {
	float t = clamp(UV.y, 0.0, 1.0);
	float wob = sin(TIME * 58.0 - t * 18.0 + VERTEX.x * 7.0) * shimmer_amp * t;
	VERTEX.x += NORMAL.x * wob;
	VERTEX.z += NORMAL.z * wob;
}

void fragment() {
	float t = clamp(UV.y, 0.0, 1.0);
	float ndv = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float radial = pow(clamp(ndv, 0.0, 1.0), 1.45);

	// High-frequency supersonic exhaust turbulence
	float pulse = 0.90
		+ 0.07 * sin(TIME * 52.0 - t * 28.0)
		+ 0.05 * cos(TIME * 81.0 - t * 44.0)
		+ 0.03 * sin(TIME * 119.0 + UV.x * 18.85);

	// Crisp standing Mach Shock Diamonds
	float wave = pow(max(0.0, sin(t * 3.1415926 * diamond_count - TIME * 5.2)), 4.5);
	float diamond_env = smoothstep(0.02, 0.12, t) * smoothstep(0.90, 0.18, t);
	float diamonds = wave * diamond_env * pow(radial, 1.65);

	float base_hot = smoothstep(0.30, 0.0, t);
	float tail_fade = pow(1.0 - t, 1.55);
	float body = tail_fade * radial * pulse;

	vec3 col = mix(outer_col, core_col, clamp(base_hot * 0.85 + radial * 0.28, 0.0, 1.0));
	col += diamond_col * (diamonds * 2.1);
	col += vec3(1.0, 0.97, 0.93) * (base_hot * radial * 0.95);

	float alpha = clamp((body * 0.80 + diamonds * 0.92) * smoothstep(0.0, 0.035, t), 0.0, 1.0);
	ALBEDO = col * intensity;
	ALPHA = alpha;
}
