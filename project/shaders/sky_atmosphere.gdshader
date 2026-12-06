shader_type sky;
render_mode use_half_res_pass;

// ============================================================================
// SKY STRIKE 3D 2.0 — BLAZING HIGH-NOON SUNNY DESERT SKY & CIRRUS DOME
// - Single locked bright midday desert weather (Iran / Persian Gulf theater)
// - Rich azure zenith, warm golden-ivory arid horizon dust haze for HUGE scale
// - Crisp sun disc with Mie atmospheric scattering & desert lower-hemisphere
//   bounce so fighter bellies & skyscraper glass reflect authentic warm sand!
// - Delicate high-altitude cirrus & sparse sunlit fair-weather cumulus clouds
// ============================================================================

uniform sampler2D source_panorama : filter_linear, source_color, hint_default_black;
uniform vec3 sun_dir = vec3(0.45, 0.82, -0.36);
uniform vec3 sun_color : source_color = vec3(1.0, 0.96, 0.88);
uniform int weather_id = 0; // Always 0 (High-Noon Sunny Desert)
uniform float energy_mul = 1.05;
uniform float cloud_coverage = 0.30;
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
	return (1.0 - g2) / (4.0 * 3.14159 * pow(max(0.05, 1.0 + g2 - 2.0 * g * c), 1.5));
}

void sky() {
	vec3 rd = normalize(EYEDIR);
	vec3 sdir = normalize(sun_dir);
	float t = TIME + time_offset;

	// Blend real 4K HDRI radiance softly with crisp Iranian midday Rayleigh/Mie sky
	vec2 p_uv = vec2(atan(rd.x, -rd.z) / (2.0 * PI) + 0.5, acos(clamp(rd.y, -1.0, 1.0)) / PI);
	vec3 pano = texture(source_panorama, p_uv).rgb;

	float up = clamp(rd.y, 0.0, 1.0);
	float sun_cos = dot(rd, sdir);
	float mie = clamp(hg_phase(sun_cos, 0.78) * 0.16, 0.0, 2.2);
	float sun_disc = smoothstep(0.99935, 0.99985, sun_cos);

	// Blazing arid desert sky: rich azure zenith melting into thick warm sunlit golden-amber dust horizon!
	vec3 day_zenith = vec3(0.10, 0.31, 0.72);
	vec3 day_mid    = vec3(0.38, 0.59, 0.86);
	vec3 day_horiz  = vec3(0.95, 0.82, 0.61);
	vec3 grad = mix(day_horiz, mix(day_mid, day_zenith, smoothstep(0.18, 0.76, up)), smoothstep(0.0, 0.28, up));
	vec3 base_sky = mix(pano * vec3(1.06, 0.98, 0.86), grad, 0.76);
	// Strong dry-dust golden Mie scattering halo around scorching desert sun!
	base_sky += vec3(1.05, 0.88, 0.60) * mie * 0.92;
	base_sky += vec3(1.0, 0.82, 0.54) * pow(1.0 - up, 5.2) * (0.28 + 0.22 * max(sun_cos, 0.0));
	base_sky += sun_color * sun_disc * 18.0 * smoothstep(0.0, 0.05, rd.y);

	// Warm sunlit golden-ochre sand lower hemisphere bounce!
	if (rd.y < 0.0) {
		base_sky = mix(day_horiz * 0.76, vec3(0.45, 0.33, 0.20), clamp(-rd.y * 3.8, 0.0, 1.0));
	}

	vec3 col = base_sky;
	if (rd.y > 0.018) {
		float h_fade = smoothstep(0.018, 0.16, rd.y);
		float inv_y = 1.0 / (rd.y + 0.125);

		// Layer 1: High-altitude wispy desert cirrus (11,000 m)
		vec2 c_uv = rd.xz * (inv_y * 0.50) + vec2(t * 0.0014, -t * 0.0007);
		vec2 c_warp = vec2(fbm3(c_uv * 0.75), fbm3(c_uv * 0.75 + 4.3)) * 0.90;
		float cirrus_n = fbm5(vec2(c_uv.x * 3.0 + c_warp.x, c_uv.y * 0.90 + c_warp.y));
		float cirrus = smoothstep(0.58, 0.85, cirrus_n) * h_fade * 0.34;
		col = mix(col, vec3(1.0, 0.99, 0.96), cirrus * 0.55);

		// Layer 2: Sparse sunlit bright white fair-weather cumulus puffs (keeps sky crisp & sunny!)
		vec2 p = rd.xz * (inv_y * 0.85) + vec2(t * 0.0032, t * 0.0015);
		vec2 sun_step = sdir.xz * 0.14;
		float billow = fbm5(p) * 0.72 + fbm3(p * 2.8) * 0.28;
		float cov = 0.62;
		float dens = smoothstep(cov, 0.84, billow) * h_fade * 0.88;
		if (dens > 0.004) {
			float thick = clamp((fbm5(p + sun_step * 0.45) * 0.65 + fbm3(p + sun_step * 1.1) * 0.35) - cov * 0.88, 0.0, 1.0);
			float lit = exp(-thick * 2.1);
			float silver = clamp(hg_phase(sun_cos, 0.74) * 0.30, 0.0, 0.9) * (1.0 - thick * 0.7);
			vec3 c_shade = vec3(0.56, 0.64, 0.76);
			vec3 c_lit   = vec3(1.12, 1.09, 1.03);
			vec3 c_col = mix(c_shade, c_lit, lit) + sun_color * silver * 0.45;
			// Soft arid horizon blend
			c_col = mix(day_horiz, c_col, smoothstep(0.02, 0.22, rd.y));
			col = mix(col, c_col, dens);
		}
	}

	COLOR = max(col * energy_mul, vec3(0.0));
}
