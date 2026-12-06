shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

// ============================================================================
// SKY STRIKE 3D 2.0 — REALISTIC SUPERSONIC MACH-DIAMOND AFTERBURNER PLUME
// - Sharp standing Mach shock-diamonds, fierce blue-white inner nozzle throat,
//   flickering amber-orange turbulent exhaust corona & smooth zero-seam fade!
// ============================================================================

uniform vec3 core_col : source_color = vec3(0.72, 0.88, 1.0);
uniform vec3 outer_col : source_color = vec3(1.0, 0.42, 0.06);
uniform vec3 diamond_col : source_color = vec3(1.0, 0.92, 0.68);
uniform float intensity = 4.2;
uniform float diamond_count = 6.5;
uniform float shimmer_amp = 0.055;

void vertex() {
	float t = clamp(UV.y, 0.0, 1.0);
	float wob = (sin(TIME * 68.0 - t * 22.0 + VERTEX.x * 8.0) * 0.65
		+ cos(TIME * 104.0 - t * 34.0 + VERTEX.y * 9.0) * 0.35) * shimmer_amp * t;
	VERTEX.x += NORMAL.x * wob;
	VERTEX.z += NORMAL.z * wob;
}

void fragment() {
	float t = clamp(UV.y, 0.0, 1.0);
	float ndv = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float radial = pow(clamp(ndv, 0.0, 1.0), 1.55);

	// High-frequency supersonic shock-cell combustion flicker
	float pulse = 0.88
		+ 0.08 * sin(TIME * 64.0 - t * 32.0)
		+ 0.06 * cos(TIME * 97.0 - t * 48.0)
		+ 0.04 * sin(TIME * 142.0 + UV.x * 25.13);

	// Razor-crisp standing Mach shock diamonds (brightest nodes near throat, decaying smoothly!)
	float d_wave = sin(t * 3.1415926 * diamond_count - TIME * 4.2);
	float shock_node = pow(max(0.0, d_wave), 6.0);
	float d_env = smoothstep(0.015, 0.085, t) * smoothstep(0.92, 0.14, t);
	float diamonds = shock_node * d_env * pow(radial, 1.45);

	// Hot translucent exhaust jet shear sheath
	float throat = smoothstep(0.26, 0.0, t);
	float tail_fade = pow(1.0 - t, 1.65);
	float sheath = tail_fade * radial * pulse;

	vec3 col = mix(outer_col, core_col, clamp(throat * 0.72 + radial * 0.32, 0.0, 1.0));
	col += mix(vec3(0.68, 0.86, 1.0), diamond_col, smoothstep(0.05, 0.55, t)) * (diamonds * 3.2);
	col += vec3(1.0, 0.96, 0.88) * (throat * radial * 1.35);

	float entry = smoothstep(0.0, 0.025, t);
	float alpha = clamp((sheath * 0.82 + diamonds * 0.98) * entry, 0.0, 1.0);
	ALBEDO = col * intensity;
	ALPHA = alpha;
}
