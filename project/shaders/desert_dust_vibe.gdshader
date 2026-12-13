shader_type canvas_item;
render_mode blend_mix;

// ============================================================================
// SKY STRIKE 3D — SUPER-FAST LINEAR MICRO-DUST & WAR THUNDER SUN GLARE
// - 3 parallax layers of ultra-tiny sunlit dust motes flying strictly linearly
//   along the wind/flight vector (ZERO swirling or vortex patterns!)
// - Single hardware FBM tap for subtle desert horizon heat & sun flare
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

float micro_dust_layer(vec2 uv, float t, vec2 grid, vec2 vel, float radius_base, float density_thresh) {
	vec2 p = uv * grid + vel * t;
	vec2 id = floor(p);
	float rnd = hash21(id);
	if (rnd < density_thresh) {
		return 0.0;
	}
	vec2 f = fract(p) - 0.5;
	vec2 j = vec2(hash21(id + 13.7) - 0.5, hash21(id + 41.3) - 0.5) * 0.62;
	vec2 d = (f - j) * vec2(0.75, 1.33);
	float r = radius_base * mix(0.65, 1.35, fract(rnd * 19.3));
	float m = smoothstep(r, 0.0, length(d));
	float glint = 0.55 + 0.45 * fract(rnd * 7.1 + t * 0.35);
	return m * m * glint;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float t = TIME;
	float di = clamp(dust_intensity, 0.0, 1.35);
	float sv = clamp(sun_visible, 0.0, 1.0);
	vec2 sun_uv = vec2(sun_screen_x, sun_screen_y);

	// 1. Subtle parched desert horizon warmth (1 hardware FBM tap!)
	float horizon_belt = exp(-pow((uv.y - 0.47) * 4.6, 2.0));
	float h_var = 0.85 + 0.15 * texture(fbm_tex, vec2(uv.x * 1.4 - t * 0.025, uv.y * 0.8)).r;
	float heat_a = horizon_belt * h_var * (0.015 + 0.014 * sv) * clamp(di, 0.30, 1.1);

	// 2. Optical Sun Corona + Crisp Anamorphic Streak + Subtle Lens Ghosts
	vec2 ds = (uv - sun_uv) * vec2(1.77, 1.0);
	float d_sun = length(ds);
	float side_w = exp(-dot(ds * vec2(1.2, 1.5), ds * vec2(1.2, 1.5)));
	float sun_veil = side_w * 0.028 * (0.20 + 0.80 * sv);
	float bloom_core = exp(-d_sun * 9.5) * 0.115 * sv;
	float anamorphic = exp(-abs(uv.y - sun_uv.y) * 62.0) * exp(-abs(uv.x - sun_uv.x) * 4.0) * 0.105 * sv;
	float ghost_a = 0.0;
	if (sv > 0.08) {
		vec2 axis = vec2(0.5, 0.5) - sun_uv;
		vec2 g1 = (uv - (vec2(0.5, 0.5) + axis * 0.45)) * vec2(1.77, 1.0);
		float r1 = smoothstep(0.065, 0.018, length(g1)) * 0.028;
		ghost_a = r1 * sv;
	}
	float sun_a = sun_veil + bloom_core + anamorphic + ghost_a;
	vec3 sun_rgb = mix(vec3(1.0, 0.74, 0.30), vec3(1.0, 0.93, 0.68), clamp(bloom_core * 6.0 + anamorphic * 4.0, 0.0, 1.0));

	// 3. Super-tiny sunlit dust motes flying strictly LINEARLY in wind (zero swirling!)
	float motes = 0.0;
	float w_mask = smoothstep(0.06, 0.38, uv.y);
	if (w_mask > 0.01 && di > 0.05) {
		float spd = 0.65 + speed_factor * 1.45;
		float sun_spark = 1.0 + 0.85 * side_w * sv;
		motes += micro_dust_layer(uv, t, vec2(62.0, 108.0), vec2(-spd * 1.15, 0.18), 0.085, 0.86) * 0.125;
		motes += micro_dust_layer(uv, t, vec2(98.0, 174.0), vec2(-spd * 1.75, 0.28), 0.068, 0.87) * 0.095;
		motes += micro_dust_layer(uv, t, vec2(146.0, 260.0), vec2(-spd * 2.45, 0.36), 0.052, 0.88) * 0.072;
		motes *= sun_spark;
	}
	float mote_a = motes * di * w_mask;

	// 4. Subtle bronze perimeter vignette
	vec2 vc = (uv - 0.5) * vec2(1.16, 1.06);
	float vig_a = smoothstep(0.58, 1.02, length(vc)) * 0.16 * clamp(di, 0.45, 1.2);
	vec3 vig_col = vec3(0.07, 0.05, 0.03);

	float warm_a = clamp(heat_a + sun_a + mote_a, 0.0, 0.22);
	vec3 warm_rgb = (
		vec3(1.0, 0.81, 0.47) * heat_a
		+ sun_rgb * sun_a
		+ vec3(1.0, 0.88, 0.62) * mote_a
	) / max(0.0001, warm_a);
	float out_a = clamp(warm_a + vig_a * (1.0 - warm_a), 0.0, 0.46);
	vec3 out_rgb = (warm_rgb * warm_a + vig_col * vig_a * (1.0 - warm_a)) / max(0.0001, out_a);

	COLOR = vec4(out_rgb, out_a);
}
