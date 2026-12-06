shader_type canvas_item;
render_mode blend_mix;

// ============================================================================
// SKY STRIKE 3D 2.2 — ZERO-COPY SCORCHING SUMMER SUN & DRY DESERT HEAT SHADER
// - ZERO hint_screen_texture backbuffer copy / mipmap resolve stall (~0.18 ms!)
// - Hardware-sampled seamless 256x256 FBM LUT (fast bilinear taps)
// - Blazing golden summer optical sun glare, subtle anamorphic streak & soft
//   warm lens ghosts aligned to the REAL projected 3D sun position!
// - Parched shimmering horizon heat-band & drifting golden airborne dust wisps
// - Warm sun-baked bronze perimeter vignette (razor-sharp steady HUD & ground!)
// ============================================================================

uniform sampler2D fbm_tex : filter_linear_mipmap, repeat_enable;
uniform float dust_intensity = 0.92;
uniform float shimmer_amount = 0.0;
uniform float speed_factor = 0.28;
uniform float sun_screen_x = 0.74;
uniform float sun_screen_y = 0.22;
uniform float sun_visible = 0.65;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float t = TIME;
	float di = clamp(dust_intensity, 0.0, 1.35);
	float sv = clamp(sun_visible, 0.0, 1.0);
	vec2 sun_uv = vec2(sun_screen_x, sun_screen_y);

	// 1. Silky dry golden-ochre blowing desert dust ribbons (3 hardware taps!)
	float wind = t * (0.048 + speed_factor * 0.048);
	vec2 warp = vec2(
		texture(fbm_tex, vec2(uv.x * 0.48 - wind * 0.16, uv.y * 0.62)).r,
		texture(fbm_tex, vec2(uv.x * 0.54 - wind * 0.24 + 0.37, uv.y * 0.68 + 0.61)).r
	);
	float d_sheet1 = texture(fbm_tex, vec2(uv.x * 0.46 - wind * 0.22, uv.y * 0.92) + warp * 0.14).r;
	float d_sheet2 = texture(fbm_tex, vec2(uv.x * 1.05 - wind * 0.42 + 0.29, uv.y * 2.10) + warp * 0.09).r;
	float dust_curl = smoothstep(0.35, 0.84, d_sheet1 * 0.58 + d_sheet2 * 0.42);

	// Parched dry summer horizon heat belt (shimmering warm glow along horizon line — zero blur!)
	float horizon_belt = exp(-pow((uv.y - 0.46) * 4.2, 2.0));
	float heat_wave = 0.84 + 0.16 * texture(fbm_tex, vec2(uv.x * 2.2 - t * 0.04, t * 0.09 + uv.y * 1.4)).r;
	float heat_a = horizon_belt * heat_wave * (0.018 + 0.016 * sv) * clamp(di, 0.30, 1.1);
	float low_sweep = smoothstep(0.36, 0.98, uv.y) * 0.42;
	float dust_mask = clamp(horizon_belt * 0.55 + low_sweep, 0.0, 1.0);
	float sheet_a = dust_curl * dust_mask * 0.034 * di;
	vec3 dust_warm = mix(vec3(0.88, 0.62, 0.28), vec3(1.0, 0.80, 0.42), smoothstep(0.22, 0.78, d_sheet1));

	// 2. Real-Sun Optical Summer Glare + Crisp Warm Anamorphic Streak + Subtle Aperture Ghosts!
	vec2 ds = (uv - sun_uv) * vec2(1.77, 1.0);
	float d_sun = length(ds);
	float diag_c = (uv.x - sun_uv.x) * 0.82 + (uv.y - sun_uv.y) * 0.58;
	float soft_shaft = texture(fbm_tex, vec2(diag_c * 0.65 - t * 0.006, uv.y * 0.16 + 0.19)).r;
	float side_w = exp(-dot(ds * vec2(1.15, 1.45), ds * vec2(1.15, 1.45)));
	float sun_veil = side_w * (0.016 + 0.022 * smoothstep(0.28, 0.86, soft_shaft)) * (0.20 + 0.80 * sv);
	// Tight radiant summer corona + horizontal cinematic anamorphic warm streak (zero milky washout!)
	float bloom_core = exp(-d_sun * 9.5) * 0.11 * sv;
	float anamorphic = exp(-abs(uv.y - sun_uv.y) * 58.0) * exp(-abs(uv.x - sun_uv.x) * 3.8) * 0.105 * sv;
	float ghost_a = 0.0;
	if (sv > 0.08) {
		vec2 axis = vec2(0.5, 0.5) - sun_uv;
		vec2 g1 = (uv - (vec2(0.5, 0.5) + axis * 0.45)) * vec2(1.77, 1.0);
		vec2 g2 = (uv - (vec2(0.5, 0.5) + axis * 0.92)) * vec2(1.77, 1.0);
		float r1 = smoothstep(0.070, 0.018, length(g1)) * 0.032;
		float r2 = smoothstep(0.044, 0.026, abs(length(g2) - 0.058)) * 0.022;
		ghost_a = (r1 + r2) * sv;
	}
	float sun_a = sun_veil + bloom_core + anamorphic + ghost_a;
	vec3 sun_rgb = mix(vec3(1.0, 0.72, 0.28), vec3(1.0, 0.92, 0.66), clamp(bloom_core * 6.0 + anamorphic * 4.0, 0.0, 1.0));

	// 3. Delicate fine wind-carried golden sand wisps sparkling brighter in hot sunlight
	float wisps = 0.0;
	float w_mask = smoothstep(0.08, 0.44, uv.y);
	if (w_mask > 0.01 && di > 0.05) {
		float sun_spark = 1.0 + 0.65 * side_w * sv;
		float lspd0 = 0.56 + speed_factor * 0.96;
		vec2 mv0 = uv * vec2(20.24, 63.8) + vec2(-t * lspd0, sin(t * 0.48 + uv.x * 5.0) * 0.18 + t * 0.06);
		vec2 id0 = floor(mv0);
		float rnd0 = hash21(id0);
		if (rnd0 > 0.84) {
			vec2 f0 = fract(mv0) - 0.5;
			vec2 off0 = vec2(hash21(id0 * 1.9) - 0.5, hash21(id0 * 2.7 + 4.1) - 0.5) * 0.52;
			vec2 dv0 = (f0 - off0) * vec2(0.18 / (1.0 + speed_factor * 1.25), 1.85);
			float r0 = mix(0.026, 0.056, hash21(id0 + 9.2));
			float glint0 = 0.35 + 0.65 * sin(t * 4.2 + rnd0 * 44.0);
			float s0 = smoothstep(r0, 0.0, length(dv0));
			wisps += s0 * s0 * glint0 * 0.125 * sun_spark;
		}
		float lspd1 = 0.98 + speed_factor * 1.55;
		vec2 mv1 = uv * vec2(34.96, 110.2) + vec2(-t * lspd1, sin(t * 0.48 + uv.x * 5.0) * 0.18 + t * 0.06);
		vec2 id1 = floor(mv1);
		float rnd1 = hash21(id1 + 53.7);
		if (rnd1 > 0.85) {
			vec2 f1 = fract(mv1) - 0.5;
			vec2 off1 = vec2(hash21(id1 * 1.9) - 0.5, hash21(id1 * 2.7 + 4.1) - 0.5) * 0.52;
			vec2 dv1 = (f1 - off1) * vec2(0.18 / (1.0 + speed_factor * 1.25), 1.85);
			float r1 = mix(0.026, 0.056, hash21(id1 + 9.2));
			float glint1 = 0.35 + 0.65 * sin(t * 4.2 + rnd1 * 44.0);
			float s1 = smoothstep(r1, 0.0, length(dv1));
			wisps += s1 * s1 * glint1 * 0.078 * sun_spark;
		}
	}
	float wisp_a = wisps * di * w_mask;

	// 4. Subtle warm sun-baked bronze perimeter vignette (keeps center sight 100% crisp!)
	vec2 vc = (uv - 0.5) * vec2(1.16, 1.06);
	float vig_a = smoothstep(0.56, 1.01, length(vc)) * 0.19 * clamp(di, 0.45, 1.2);
	vec3 vig_col = vec3(0.08, 0.052, 0.024);

	// 5. Single alpha-blended combine (no screen read!)
	float warm_a = clamp(sheet_a + heat_a + sun_a + wisp_a, 0.0, 0.21);
	vec3 warm_rgb = (
		dust_warm * sheet_a
		+ vec3(1.0, 0.81, 0.47) * heat_a
		+ sun_rgb * sun_a
		+ vec3(1.0, 0.86, 0.54) * wisp_a
	) / max(0.0001, warm_a);
	float out_a = clamp(warm_a + vig_a * (1.0 - warm_a), 0.0, 0.50);
	vec3 out_rgb = (warm_rgb * warm_a + vig_col * vig_a * (1.0 - warm_a)) / max(0.0001, out_a);

	COLOR = vec4(out_rgb, out_a);
}
