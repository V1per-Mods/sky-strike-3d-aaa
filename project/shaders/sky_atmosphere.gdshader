shader_type sky;
render_mode use_half_res_pass;

// ============================================================================
// SKY STRIKE 3D 2.2 — SCORCHING SUMMER SUN & DRY ARID DESERT SKY DOME
// - Blazing radiant HDR sun disc + layered golden corona + dry-dust Mie halo
// - Rich hot cobalt-azure high zenith -> crisp dry summer turquoise mid-sky
//   -> baked golden-apricot scorching desert horizon belt!
// - Strong solar azimuth warmth so horizon glows visibly toward the sun
// - Warm sunlit golden sand lower-hemisphere bounce for authentic metal glint
// - Wispy high-altitude sunlit summer cirrus + sparse golden-rimmed cumulus
// ============================================================================

uniform sampler2D source_panorama : filter_linear, source_color, hint_default_black;
uniform vec3 sun_dir = vec3(0.51, 0.42, -0.75);
uniform vec3 sun_color : source_color = vec3(1.0, 0.93, 0.74);
uniform int weather_id = 0;
uniform float energy_mul = 1.12;
uniform float cloud_coverage = 0.26;
uniform float lightning_flash = 0.0;
uniform float time_offset = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

float fbm5(vec2 p) {
	float v = 0.0;
	float a = 0.50;
	mat2 rot = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80));
	for (int i = 0; i < 5; i++) {
		v += vnoise(p) * a;
		p = rot * p * 2.06 + vec2(13.1, -7.4);
		a *= 0.50;
	}
	return v;
}

float fbm3(vec2 p) {
	float v = vnoise(p) * 0.56;
	v += vnoise(p * 2.13 + vec2(5.2, -8.1)) * 0.29;
	v += vnoise(p * 4.31 - vec2(9.1, 3.7)) * 0.15;
	return v;
}

float hg_phase(float c, float g) {
	float g2 = g * g;
	return (1.0 - g2) / (4.0 * 3.14159 * pow(max(0.035, 1.0 + g2 - 2.0 * g * c), 1.5));
}

void sky() {
	vec3 rd = normalize(EYEDIR);
	vec3 sdir = normalize(sun_dir);
	float t = TIME + time_offset;

	// Blend 4K HDRI softly for natural sky radiance variation
	vec2 p_uv = vec2(atan(rd.x, -rd.z) / (2.0 * PI) + 0.5, acos(clamp(rd.y, -1.0, 1.0)) / PI);
	vec3 pano = texture(source_panorama, p_uv).rgb;

	float up = clamp(rd.y, 0.0, 1.0);
	float sun_cos = dot(rd, sdir);
	float sun_pos = max(sun_cos, 0.0);

	// Authentic blistering summer Rayleigh gradient: rich cobalt zenith -> vivid dry azure -> warm golden-amber desert horizon!
	vec3 day_zenith = vec3(0.04, 0.22, 0.72);
	vec3 day_mid    = vec3(0.20, 0.49, 0.86);
	vec3 day_warm_h = vec3(0.96, 0.72, 0.39);
	vec3 day_cool_h = vec3(0.84, 0.74, 0.56);
	float sun_az = pow(clamp(dot(normalize(rd.xz + vec2(1e-5)), normalize(sdir.xz + vec2(1e-5))) * 0.5 + 0.5, 0.0, 1.0), 2.4);
	vec3 day_horiz = mix(day_cool_h, day_warm_h, sun_az);

	vec3 upper_grad = mix(day_mid, day_zenith, smoothstep(0.08, 0.56, up));
	vec3 grad = mix(day_horiz, upper_grad, smoothstep(0.0, 0.14, up));
	vec3 base_sky = mix(pano * vec3(1.02, 0.90, 0.72), grad, 0.86);

	// Crisp scorching dry-air Mie halo + tight layered golden corona + distinct blazing HDR sun disc!
	float mie_wide = clamp(hg_phase(sun_cos, 0.76) * 0.14, 0.0, 1.2);
	float mie_tight = clamp(hg_phase(sun_cos, 0.94) * 0.10, 0.0, 3.8);
	float corona_mid = pow(sun_pos, 26.0);
	float corona_hot = pow(sun_pos, 180.0);
	float corona_rim = pow(sun_pos, 1050.0);
	float sun_disc = smoothstep(0.9986, 0.99945, sun_cos);
	float sun_core = smoothstep(0.99935, 0.99982, sun_cos);
	float above_h = smoothstep(-0.02, 0.04, rd.y);

	base_sky += vec3(1.02, 0.69, 0.30) * mie_wide * 0.34 * above_h;
	base_sky += vec3(1.06, 0.78, 0.38) * corona_mid * 0.28 * above_h;
	base_sky += vec3(1.12, 0.88, 0.52) * (mie_tight * 0.24 + corona_hot * 0.85) * above_h;
	base_sky += vec3(1.0, 0.90, 0.66) * corona_rim * 2.8 * above_h;
	// Warm amber dry-heat horizon belt (rich without blowing out to white!)
	base_sky += vec3(1.02, 0.68, 0.28) * pow(1.0 - up, 5.4) * (0.12 + 0.26 * sun_az);

	// Distinct blazing visible HDR sun disc (molten golden limb -> incandescent solar white core!)
	vec3 disc_rgb = mix(vec3(1.0, 0.76, 0.34), vec3(1.0, 0.97, 0.86), sun_core);
	base_sky += disc_rgb * sun_disc * 18.0 * above_h;

	// Warm sunlit baked-ochre sand lower hemisphere bounce (lights fighter bellies & canopies warmly!)
	if (rd.y < 0.0) {
		base_sky = mix(day_horiz * 0.78, vec3(0.52, 0.36, 0.19), clamp(-rd.y * 3.6, 0.0, 1.0));
	}

	vec3 col = base_sky;
	if (rd.y > 0.020) {
		float h_fade = smoothstep(0.020, 0.16, rd.y);
		float inv_y = 1.0 / (rd.y + 0.13);

		// Layer 1: High-altitude wispy dry summer cirrus (11 km) with golden sunward glow
		vec2 c_uv = rd.xz * (inv_y * 0.48) + vec2(t * 0.0012, -t * 0.0006);
		vec2 c_warp = vec2(fbm3(c_uv * 0.75), fbm3(c_uv * 0.75 + 4.3)) * 0.88;
		float cirrus_n = fbm5(vec2(c_uv.x * 3.0 + c_warp.x, c_uv.y * 0.88 + c_warp.y));
		float cirrus = smoothstep(0.60, 0.87, cirrus_n) * h_fade * 0.32 * (1.0 - sun_disc * 0.92);
		vec3 cirrus_col = mix(vec3(1.0, 0.98, 0.93), vec3(1.18, 0.97, 0.72), sun_pos * sun_pos);
		col = mix(col, cirrus_col, cirrus * 0.52);

		// Layer 2: Sparse dry fair-weather cumulus banks (silver-gold sun edges, crisp open sky!)
		vec2 p = rd.xz * (inv_y * 0.84) + vec2(t * 0.0028, t * 0.0013);
		vec2 sun_step = sdir.xz * 0.14;
		float billow = fbm5(p) * 0.72 + fbm3(p * 2.8) * 0.28;
		float cov = 0.66;
		float dens = smoothstep(cov, 0.86, billow) * h_fade * 0.84 * (1.0 - sun_disc * 0.95);
		if (dens > 0.004) {
			float thick = clamp((fbm5(p + sun_step * 0.45) * 0.65 + fbm3(p + sun_step * 1.1) * 0.35) - cov * 0.88, 0.0, 1.0);
			float lit = exp(-thick * 2.0);
			float silver = clamp(hg_phase(sun_cos, 0.78) * 0.38, 0.0, 1.2) * (1.0 - thick * 0.65);
			vec3 c_shade = vec3(0.58, 0.63, 0.72);
			vec3 c_lit   = vec3(1.16, 1.07, 0.92);
			vec3 c_col = mix(c_shade, c_lit, lit) + vec3(1.0, 0.88, 0.62) * silver * 0.55;
			c_col = mix(day_horiz, c_col, smoothstep(0.02, 0.22, rd.y));
			col = mix(col, c_col, dens);
		}
	}

	COLOR = max(col * energy_mul, vec3(0.0));
}
