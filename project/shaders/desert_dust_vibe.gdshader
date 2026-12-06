shader_type canvas_item;
render_mode blend_mix;

// ============================================================================
// SKY STRIKE 3D 2.0 — ZERO-COPY ARID DESERT DUST ATMOSPHERE SHADER (FAST!)
// - ZERO hint_screen_texture backbuffer copy / mipmap resolve stall!
// - Hardware-sampled seamless 256x256 FBM texture (3 taps vs 80 procedural hashes)
// - Pure steady alpha-blended golden-ochre blowing sand sheets & horizon veil
// - Broad soft sunlit diagonal golden dust scatter from sun side
// - Delicate wind-stretched airborne golden sand wisps + warm perimeter vignette
// - 100% razor-sharp steady ground, buildings, jet & sights at ANY altitude!
// ============================================================================

uniform sampler2D fbm_tex : filter_linear_mipmap, repeat_enable;
uniform float dust_intensity = 0.88;
uniform float shimmer_amount = 0.0;    // Kept for API compatibility (steady unwarped frame)
uniform float speed_factor = 0.28;
uniform float sun_screen_x = 0.72;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float t = TIME;
	float di = clamp(dust_intensity, 0.0, 1.30);

	// 1. Domain-warped silky translucent wind-swept golden desert dust ribbons (3 hardware taps!)
	float wind = t * (0.046 + speed_factor * 0.048);
	vec2 warp = vec2(
		texture(fbm_tex, vec2(uv.x * 0.48 - wind * 0.16, uv.y * 0.62)).r,
		texture(fbm_tex, vec2(uv.x * 0.54 - wind * 0.24 + 0.37, uv.y * 0.68 + 0.61)).r
	);
	float d_sheet1 = texture(fbm_tex, vec2(uv.x * 0.46 - wind * 0.22, uv.y * 0.92) + warp * 0.14).r;
	float d_sheet2 = texture(fbm_tex, vec2(uv.x * 1.05 - wind * 0.42 + 0.29, uv.y * 2.10) + warp * 0.09).r;
	float dust_curl = smoothstep(0.36, 0.84, d_sheet1 * 0.58 + d_sheet2 * 0.42);

	// Soft horizon accumulation band + gentle drifting floor haze (clear center sight readability)
	float horizon_belt = exp(-pow((uv.y - 0.44) * 3.2, 2.0)) * 0.65;
	float low_sweep = smoothstep(0.22, 0.96, uv.y) * 0.72;
	float dust_mask = clamp(horizon_belt + low_sweep, 0.0, 1.0);
	float sheet_a = dust_curl * dust_mask * 0.092 * di;
	vec3 dust_warm = mix(vec3(0.86, 0.67, 0.40), vec3(0.97, 0.82, 0.56), smoothstep(0.22, 0.78, d_sheet1));

	// 2. Broad organic sunlit golden dust scatter from sun side (ZERO pinwheel rays!)
	float dx_s = (uv.x - sun_screen_x) * 1.08;
	float dy_s = max(0.0, uv.y - 0.04) * 1.50;
	float side_w = exp(-(dx_s * dx_s + dy_s * dy_s));
	float diag_c = (uv.x - sun_screen_x) * 0.80 + uv.y * 0.58;
	float soft_shaft = texture(fbm_tex, vec2(diag_c * 0.55 - t * 0.005, uv.y * 0.14 + 0.19)).r;
	float sun_a = side_w * (0.036 + 0.044 * smoothstep(0.26, 0.84, soft_shaft)) * (0.35 + 0.65 * di);

	// 3. Delicate fine wind-carried golden sand wisps glinting in hot sunlight
	float wisps = 0.0;
	float w_mask = smoothstep(0.10, 0.45, uv.y);
	if (w_mask > 0.01 && di > 0.05) {
		float lspd0 = 0.55 + speed_factor * 0.95;
		vec2 mv0 = uv * vec2(20.24, 63.8) + vec2(-t * lspd0, sin(t * 0.48 + uv.x * 5.0) * 0.18 + t * 0.06);
		vec2 id0 = floor(mv0);
		float rnd0 = hash21(id0);
		if (rnd0 > 0.85) {
			vec2 f0 = fract(mv0) - 0.5;
			vec2 off0 = vec2(hash21(id0 * 1.9) - 0.5, hash21(id0 * 2.7 + 4.1) - 0.5) * 0.52;
			vec2 dv0 = (f0 - off0) * vec2(0.18 / (1.0 + speed_factor * 1.25), 1.85);
			float r0 = mix(0.026, 0.054, hash21(id0 + 9.2));
			float glint0 = 0.35 + 0.65 * sin(t * 3.8 + rnd0 * 44.0);
			float s0 = smoothstep(r0, 0.0, length(dv0));
			wisps += s0 * s0 * glint0 * 0.115;
		}
		float lspd1 = 0.98 + speed_factor * 1.55;
		vec2 mv1 = uv * vec2(34.96, 110.2) + vec2(-t * lspd1, sin(t * 0.48 + uv.x * 5.0) * 0.18 + t * 0.06);
		vec2 id1 = floor(mv1);
		float rnd1 = hash21(id1 + 53.7);
		if (rnd1 > 0.86) {
			vec2 f1 = fract(mv1) - 0.5;
			vec2 off1 = vec2(hash21(id1 * 1.9) - 0.5, hash21(id1 * 2.7 + 4.1) - 0.5) * 0.52;
			vec2 dv1 = (f1 - off1) * vec2(0.18 / (1.0 + speed_factor * 1.25), 1.85);
			float r1 = mix(0.026, 0.054, hash21(id1 + 9.2));
			float glint1 = 0.35 + 0.65 * sin(t * 3.8 + rnd1 * 44.0);
			float s1 = smoothstep(r1, 0.0, length(dv1));
			wisps += s1 * s1 * glint1 * 0.072;
		}
	}
	float wisp_a = wisps * di * w_mask;

	// 4. Subtle dark-ochre dusty perimeter vignette
	vec2 vc = (uv - 0.5) * vec2(1.18, 1.08);
	float vig_a = smoothstep(0.56, 0.99, length(vc)) * 0.155 * di;
	vec3 vig_col = vec3(0.09, 0.065, 0.04);

	// 5. Premultiplied-equivalent Porter-Duff combine into single alpha-blended pass (no screen read!)
	float warm_a = clamp(sheet_a + sun_a + wisp_a, 0.0, 0.38);
	vec3 warm_rgb = (dust_warm * sheet_a + vec3(1.0, 0.85, 0.54) * sun_a + vec3(0.98, 0.83, 0.56) * wisp_a) / max(0.0001, warm_a);
	float out_a = clamp(warm_a + vig_a * (1.0 - warm_a), 0.0, 0.46);
	vec3 out_rgb = (warm_rgb * warm_a + vig_col * vig_a * (1.0 - warm_a)) / max(0.0001, out_a);

	COLOR = vec4(out_rgb, out_a);
}
